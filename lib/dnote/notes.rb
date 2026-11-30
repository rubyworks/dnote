require 'pathname'
require 'dnote/note'

module DNote

  # = Developer Notes
  #
  # This class goes through you source files and compiles a list
  # of any labeled comments. Labels are all-cap single word prefixes
  # to a comment ending in a colon, as in <tt>TODO: Do something</tt>.
  #
  # A label can also be written as a tag, in the manner of YARD, in which
  # case the colon isn't needed, as in <tt>@TODO Do something</tt>.
  #
  # The usual labels, +TODO+, +FIXME+, +OPTIMIZE+, +THINK+ and +DEPRECATE+,
  # are recognized as tags in lower case too, so YARD's own <tt>@todo</tt>
  # tag is collected.
  #
  #--
  #   TODO: Add ability to read header notes. They often
  #         have a outline format, rather then the single line.
  #++
  class Notes
    include Enumerable

    # Default paths (all ruby scripts).
    DEFAULT_PATHS  = ["**/*.rb"]

    # The usual note labels. When no labels are asked for, all labels are
    # collected, and these are also recognized as lower-case tags.
    DEFAULT_LABELS = ['TODO', 'FIXME', 'OPTIMIZE', 'THINK', 'DEPRECATE']

    # Files to search for notes.
    attr_accessor :files

    # Labels to document. Defaults are: +TODO+, +FIXME+, +OPTIMIZE+ and +DEPRECATE+.
    attr_accessor :labels

    # Require label colon? Default is +true+.
    attr_accessor :colon

    # Specific remark marker (+nil+ for auto).
    attr_accessor :marker

    # Recognize tag notes, such as <tt>@TODO</tt>? Default is +true+.
    attr_accessor :tags

    # Link template.
    attr_accessor :url

    # Number of lines of context to show.
    attr_accessor :context

    # New set of notes for give +files+ and optional special labels.
    def initialize(files, options={})
      @files   = [files].flatten
      @labels  = [options[:labels] || DEFAULT_LABELS].flatten.compact
      @colon   = options[:colon].nil? ? true : options[:colon]
      @marker  = options[:marker] #|| '#'
      @tags    = options[:tags].nil? ? true : options[:tags]
      @url     = options[:url]
      @context = options[:context] || 0

      @remark  = {}

      parse
    end

    # Array of notes.
    def notes
      @notes
    end

    # Notes counts by label.
    def counts
      @counts ||= (
        h = {}
        by_label.each do |label, notes|
          h[label] = notes.size
        end
        h
      )
    end

    # Iterate through notes.
    def each(&block)
      notes.each(&block)
    end

    # No notes?
    def empty?
      notes.empty?
    end

    # Gather notes.
    #--
    # TODO: Play golf with Notes#parse.
    #++
    def parse
      records = []
      files.each do |fname|
        next unless File.file?(fname)
        #next unless fname =~ /\.rb$/      # TODO: should this be done?
        mark = remark(fname)
        lineno, note, text, capt = 0, nil, nil, nil
        File.readlines(fname).each do |line|
          line = line.scrub unless line.valid_encoding?
          #while line = f.gets
            lineno += 1
            note = match(line, lineno, fname)
            if note
              #file = fname
              text = note.text
              capt = note.capture
              #note = {'label'=>label,'file'=>file,'line'=>line_no,'note'=>text}
              records << note
            else
              if text
                case line
                when /^\s*#{mark}+\s*$/, /^\s*#{mark}\-\-/, /^\s*#{mark}\+\+/
                  text.strip!
                  text = nil
                when /^\s*#{mark}\s*@\w/
                  # another tag, such as YARD's `@return`, ends the note
                  text.strip!
                  text = nil
                when /^\s*#{mark}/
                  if text.empty? || text[-1,1] == "\n"
                    text << line.gsub(/^\s*#{mark}\s*/,'')
                  else
                    text << "\n" << line.gsub(/^\s*#{mark}\s*/,'')
                  end
                else
                  # a line of code ends the note, and is its first line of context
                  text.strip!
                  text = nil
                  capt << line if capt && capt.size < context
                end
              else
                if line !~ /^\s*#{mark}/
                  capt << line if capt && capt.size < context
                end
              end
            end
          #end
        end
      end

      @notes  = records.sort
    end

    # Is this line a note?
    def match(line, lineno, file)
      note = (
        if labels.empty?
          match_general(line, lineno, file)
        else
          match_special(line, lineno, file)
        end
      )
      note || (tags ? match_tag(line, lineno, file) : nil)
    end

    # Match notes written as tags, such as <tt>@TODO</tt>. A tag has no
    # need of a colon, though it may have one.
    #
    # A tag in capitals is always a note. In lower case it is a note only
    # if it is one of the labels asked for, or one of the usual labels
    # when none were asked for. So YARD's <tt>@todo</tt> is collected, and
    # its <tt>@param</tt> and <tt>@return</tt> are not.
    def match_tag(line, lineno, file)
      md = match_tag_regex(file).match(line)
      return nil unless md

      name, text = md[1], md[2].to_s
      label = name.upcase

      if labels.empty?
        return nil unless name == label || DEFAULT_LABELS.include?(label)
      else
        return nil unless labels.include?(label)
      end

      Note.new(self, file, label, lineno, text, remark(file))
    end

    #
    def match_tag_regex(file)
      mark = remark(file)
      /#{mark}\s*@([A-Za-z]+)[:]?(?:\s+(.*?))?$/
    end

    # Match special notes.
    def match_special(line, lineno, file)
      rec = nil
      labels.each do |label|
        if md = match_special_regex(label, file).match(line)
          text = md[1]
          #rec = {'label'=>label,'file'=>file,'line'=>lineno,'note'=>text}
          rec = Note.new(self, file, label, lineno, text, remark(file))
        end
      end
      rec
    end

    #
    def match_special_regex(label, file)
      mark = remark(file)
      if colon
        /#{mark}\s*#{Regexp.escape(label)}[:]\s+(.*?)$/
      else
        /#{mark}\s*#{Regexp.escape(label)}[:]?\s+(.*?)$/
      end
    end

    # Match notes that are labeled with a colon.
    def match_general(line, lineno, file)
      rec = nil
      if md = match_general_regex(file).match(line)
        label, text = md[1], md[2]
        #rec = {'label'=>label,'file'=>file,'line'=>lineno,'note'=>text}
        rec = Note.new(self, file, label, lineno, text, remark(file))
      end
      return rec
    end

    # Keep in mind that general non-colon matches have a higher potential
    # of false positives.
    def match_general_regex(file)
      mark = remark(file)
      if colon
        /#{mark}\s*([A-Z]+)[:]\s+(.*?)$/
      else 
        /#{mark}\s*([A-Z]+)\s+(.*?)$/
      end
    end

    # Organize notes into a hash with labels for keys.
    def by_label
      @by_label ||= (
        list = {}
        notes.each do |note|
          list[note.label] ||= []
          list[note.label] << note
          list[note.label].sort #!{ |a,b| a.line <=> b.line }
        end
        list
      )
    end

    # Organize notes into a hash with filename for keys.
    def by_file
      @by_file ||= (
        list = {}
        notes.each do |note|
          list[note.file] ||= []
          list[note.file] << note
          list[note.file].sort! #!{ |a,b| a.line <=> b.line }
        end
        list
      )
    end

    # Organize notes into a hash with labels for keys, followed
    # by a hash with filename for keys.
    def by_label_file
      @by_label_file ||= (
        list = {}
        notes.each do |note|
          list[note.label] ||= {}
          list[note.label][note.file] ||= []
          list[note.label][note.file] << note
          list[note.label][note.file].sort! #{ |a,b| a.line <=> b.line }
        end
        list
      )
    end

    # Organize notes into a hash with filenames for keys, followed
    # by a hash with labels for keys.
    def by_file_label
      @by_file_label ||= (
        list = {}
        notes.each do |note|
          list[note.file] ||= {}
          list[note.file][note.label] ||= []
          list[note.file][note.label] << note
          list[note.file][note.label].sort! #{ |a,b| a.line <=> b.line }
        end
        list
      )
    end

    # Convert to an array of hashes.
    def to_a
      notes.map{ |n| n.to_h }
    end

    # Same as #by_label.
    def to_h
      by_label
    end

    #
    def remark(file)
      @remark[File.extname(file)] ||= (
        mark = guess_marker(file)
        Regexp.escape(mark)
      )
    end

    # Guess marker based on file extension. Fallsback to '#'
    # if the extension is unknown.
    #
    # TODO: Continue to add comment types.
    def guess_marker(file)
      return @marker if @marker # forced marker
      case File.extname(file)
      when '.js', '.c', '.cpp', '.h', '.css', '.java', '.go', '.rs', '.ts'
        '//'
      when '.bas'
        "'"
      when '.sql', '.ada', '.lua', '.hs'
        '--'
      when '.asm'
        ';'
      else
        '#'        
      end
    end

    # Convert to array of hashes then to YAML.
    #def to_yaml
    #  require 'yaml'
    #  to_a.to_yaml
    #end

    # Convert to array of hashes then to JSON.
    #def to_json
    #  begin
    #    require 'json'
    #  rescue LoadError
    #    require 'json_pure'
    #  end
    #  to_a.to_json
    #end

    # Convert to array of hashes then to a SOAP XML envelope.
    #def to_soap
    #  require 'soap/marshal'
    #  SOAP::Marshal.marshal(to_a)
    #end

    # XOXO microformat.
    #--
    # TODO: Would to_xoxo be better organized by label and or file?
    #++
    #def to_xoxo
    #  require 'xoxo'
    #  to_a.to_xoxo
    #end

  end

end

