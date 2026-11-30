require 'lemon'
require 'ae'
require 'dnote/notes'

testcase DNote::Notes do

  concern "Coverage of DNote::Notes class."

  fixtures = File.dirname(__FILE__) + '/fixtures'

  plain = fixtures + '/plain.rb'
  tags  = fixtures + '/tags.rb'
  js    = fixtures + '/sample.js'

  method :labels do
    test 'returns the list of labels' do
      notes = DNote::Notes.new([], :labels=>['TODO'])
      notes.labels.assert == ['TODO']
    end

    test 'defaults to the usual labels' do
      notes = DNote::Notes.new([])
      notes.labels.assert == DNote::Notes::DEFAULT_LABELS
    end
  end

  method :files do
    test 'returns the files attribute' do
      notes = DNote::Notes.new(["example1.rb"])
      notes.files.assert == ["example1.rb"]
    end
  end

  method :files= do
    test 'changes the files attribute' do
      notes = DNote::Notes.new([])
      notes.files = ["example1.rb"]
      notes.files.assert == ["example1.rb"]
    end
  end

  method :match_general do
    test 'matches any label with a colon' do
      notes = DNote::Notes.new([])
      line, lineno, file = "# TODO: Do something or another!", 1, "foo.rb"
      rec = notes.match_general(line, lineno, file)
      rec.to_h.assert == {'label'=>"TODO",'file'=>file,'line'=>lineno,'text'=>"Do something or another!"}
    end

    test 'does not match a constant path' do
      notes = DNote::Notes.new([])
      notes.match_general("# Foo::Bar is a class", 1, "foo.rb").assert == nil
    end
  end

  method :match_special do
    test 'matches a label asked for' do
      notes = DNote::Notes.new([], :labels=>['TODO'])
      line, lineno, file = "# TODO: Do something or another!", 1, "foo.rb"
      rec = notes.match_special(line, lineno, file)
      rec.to_h.assert == {'label'=>"TODO",'file'=>file,'line'=>lineno,'text'=>"Do something or another!"}
    end

    test 'does not match other labels' do
      notes = DNote::Notes.new([], :labels=>['TODO'])
      notes.match_special("# FIXME: Do something", 1, "foo.rb").assert == nil
    end

    test 'can do without the colon' do
      notes = DNote::Notes.new([], :labels=>['TODO'], :colon=>false)
      rec = notes.match_special("# TODO Do something", 1, "foo.rb")
      rec.text.assert == "Do something"
    end
  end

  method :match_tag do
    test 'matches a tag in capitals' do
      notes = DNote::Notes.new([], :labels=>[])
      rec = notes.match_tag("# @WHATEVER Do something", 3, "foo.rb")
      rec.to_h.assert == {'label'=>"WHATEVER",'file'=>"foo.rb",'line'=>3,'text'=>"Do something"}
    end

    test 'matches a tag with a colon' do
      notes = DNote::Notes.new([], :labels=>[])
      notes.match_tag("# @TODO: Do something", 1, "foo.rb").text.assert == "Do something"
    end

    test 'matches the usual labels in lower case' do
      notes = DNote::Notes.new([], :labels=>[])
      rec = notes.match_tag("# @todo Do something", 1, "foo.rb")
      rec.label.assert == "TODO"
    end

    test 'does not match other lower case tags' do
      notes = DNote::Notes.new([], :labels=>[])
      notes.match_tag("# @param name [String] the name", 1, "foo.rb").assert == nil
      notes.match_tag("# @count = 1", 1, "foo.rb").assert == nil
    end

    test 'matches only the labels asked for, in either case' do
      notes = DNote::Notes.new([], :labels=>['NOTE'])
      notes.match_tag("# @note Something", 1, "foo.rb").label.assert == "NOTE"
      notes.match_tag("# @NOTE Something", 1, "foo.rb").label.assert == "NOTE"
      notes.match_tag("# @TODO Something", 1, "foo.rb").assert == nil
    end
  end

  method :notes do
    test 'collects the notes of a file in order' do
      notes = DNote::Notes.new([plain], :labels=>[])
      notes.notes.map{ |n| [n.label, n.line] }.assert == [['TODO', 3], ['FIXME', 5], ['OPTIMIZE', 11]]
    end

    test 'collects tags along with plain notes' do
      notes = DNote::Notes.new([tags], :labels=>[])
      notes.notes.map{ |n| [n.label, n.line] }.assert == [['TODO', 3], ['TODO', 6], ['THINK', 9], ['FIXME', 11]]
    end

    test 'leaves tags out when asked to' do
      notes = DNote::Notes.new([tags], :labels=>[], :tags=>false)
      notes.assert.empty?
    end
  end

  method :parse do
    test 'continues a note over following comment lines' do
      notes = DNote::Notes.new([plain], :labels=>[])
      notes.notes[1].text.assert == "And this is something urgent,\nwhich goes on to a second line."
    end

    test 'ends a tag note at the next tag' do
      notes = DNote::Notes.new([tags], :labels=>[])
      notes.notes[0].text.assert == "Refactor this,\nover two lines."
      notes.notes[1].text.assert == "A YARD todo."
    end

    test 'uses the comment marker of the language' do
      notes = DNote::Notes.new([js], :labels=>[])
      notes.notes.map{ |n| n.text }.assert == ["Write some Javascript."]
    end

    test 'skips paths that are not files' do
      notes = DNote::Notes.new([fixtures], :labels=>[])
      notes.assert.empty?
    end

    test 'captures lines of code as context' do
      notes = DNote::Notes.new([js], :labels=>[], :context=>2)
      notes.notes[0].code.assert == "function sample() {\n  return 1;\n"
    end
  end

  method :counts do
    test 'counts notes by label' do
      notes = DNote::Notes.new([plain, tags], :labels=>[])
      notes.counts.assert == {'TODO'=>3, 'FIXME'=>2, 'OPTIMIZE'=>1, 'THINK'=>1}
    end
  end

  method :by_label do
    test 'groups notes by label' do
      notes = DNote::Notes.new([plain, js], :labels=>[])
      notes.by_label.keys.assert == ['TODO', 'FIXME', 'OPTIMIZE']
      notes.by_label['TODO'].size.assert == 2
    end
  end

  method :by_label_file do
    test 'groups notes by label and then file, after by_label was used' do
      notes = DNote::Notes.new([plain, js], :labels=>[])
      notes.by_label
      notes.by_label_file['TODO'].keys.assert == [plain, js]
    end
  end

  method :by_file_label do
    test 'groups notes by file and then label, after by_file was used' do
      notes = DNote::Notes.new([plain, js], :labels=>[])
      notes.by_file
      notes.by_file_label[plain].keys.assert == ['TODO', 'FIXME', 'OPTIMIZE']
    end
  end

end
