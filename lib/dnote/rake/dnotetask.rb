require 'rake'
require 'rake/tasklib'
require 'rake/clean'

module DNote

  # = Developer's Notes Rake Task
  #
  #   require 'dnote/rake/dnotetask'
  #
  #   DNote::RakeTask.new do |t|
  #     t.files   = 'lib/**/*.rb'
  #     t.formats = ['html', 'md']
  #     t.output  = 'doc/notes'
  #   end
  #
  # This defines a +dnote+ task that writes the notes, and a
  # +dnote:clobber+ task that removes them, which +clobber+ also runs.
  class RakeTask < Rake::TaskLib

    # Default note labels to looked for in source code.
    DEFAULT_LABELS = ['TODO', 'FIXME', 'OPTIMIZE', 'DEPRECATE']

    # Name of the task. Defaults to +dnote+.
    attr_accessor :name

    # File paths to search.
    attr_accessor :files

    # Labels to document. By default all labels are collected.
    attr_accessor :labels

    # Formats (xml, html, rdoc, rdoc/list and so on). The default is
    # +index+, which is the +html+ format saved as <tt>index.html</tt>.
    attr_accessor :formats

    # Exclude paths.
    attr_accessor :exclude

    # Ignore paths based on any part of pathname.
    attr_accessor :ignore

    # Output directory to save notes file. Defaults to <tt>log/dnote/</tt>.
    # It is made if it does not exist.
    attr_reader :output

    # Title to use if template can use it.
    attr_accessor :title

    #
    def output=(path)
      @output = Pathname.new(path)
    end

    # Define the tasks. The task object is yielded for settings.
    def initialize(name='dnote')
      @name = name.to_s
      init
      yield(self) if block_given?
      define
    end

    #
    def init
      require 'pathname'
      require 'dnote'
      require 'dnote/format'
      @files   = "**/*.rb"
      @output  = Pathname.new('log/dnote')
      @formats = ['index']
      @labels  = nil
    end

    #
    def define
      desc "Collect Developer's Notes"
      task name do
        document
      end
      task "#{name}:clobber" do
        clean
      end
      task :clobber => ["#{name}:clobber"]
    end

    # Generate notes document(s).
    def document
      abort "dnote: #{output} is not a directory" if output.exist? && !output.directory?

      dryrun = Rake.application.options.dryrun

      formats.each do |format|
        session = ::DNote::Session.new do |s|
          s.paths   = [files].flatten.compact
          s.exclude = exclude
          s.ignore  = ignore
          s.labels  = [labels].flatten.compact
          s.title   = title if title
          s.dryrun  = dryrun
        end

        if format == 'index'
          session.format = 'html'
          session.output = (output + 'index.html').to_s
        else
          session.format = format
          session.output = output.to_s + '/'
        end

        output.mkpath unless dryrun
        session.run
      end
    end

    # Remove output files.
    def clean
      formats.each do |format|
        rm_f output_file(format).to_s
      end
    end

    # The file a format is written to.
    def output_file(format)
      if format == 'index'
        output + "index.html"
      else
        type = format.split('/').first
        ext  = ::DNote::Format::EXTENSIONS[type] || type
        output + "notes.#{ext}"
      end
    end

  end

end
