require 'lemon'
require 'ae'
require 'tmpdir'
require 'json'
require 'yaml'
require 'dnote'

testcase DNote::Session do

  concern "Running DNote as the command line does, for each format."

  fixtures = 'test/fixtures'

  # Run a session, returning what it wrote to the output file.
  run = lambda do |settings|
    Dir.mktmpdir do |dir|
      file = File.join(dir, 'notes.out')
      session = DNote::Session.new do |s|
        s.paths  = [fixtures]
        s.output = file
        settings.each{ |k, v| s.__send__("#{k}=", v) }
      end
      err, $stderr = $stderr, StringIO.new
      begin
        session.run
      ensure
        $stderr = err
      end
      File.exist?(file) ? File.read(file) : nil
    end
  end

  method :files do
    test 'takes in everything under a directory' do
      session = DNote::Session.new(:paths=>[fixtures])
      session.files.sort.assert == %w{plain.rb sample.js tags.rb}.map{ |f| "#{fixtures}/#{f}" }
    end

    test 'leaves out excluded paths' do
      session = DNote::Session.new(:paths=>[fixtures], :exclude=>["#{fixtures}/*.js"])
      session.files.sort.assert == %w{plain.rb tags.rb}.map{ |f| "#{fixtures}/#{f}" }
    end

    test 'leaves out ignored names' do
      session = DNote::Session.new(:paths=>[fixtures], :ignore=>['tags.rb'])
      session.files.sort.assert == %w{plain.rb sample.js}.map{ |f| "#{fixtures}/#{f}" }
    end
  end

  method :run do
    formats = %w{text md rdoc html xml}.map{ |f| [f, "#{f}/file", "#{f}/label", "#{f}/list"] }.flatten

    formats.each do |format|
      test "renders the #{format} format" do
        out = run.call(:format=>format, :context=>2)
        out.assert.include?('Write some Javascript.')
        out.assert.include?('A YARD todo.')
      end
    end

    test 'renders the json format' do
      list = JSON.parse(run.call(:format=>'json'))
      list.size.assert == 8
      list.first.assert == {
        'label'=>'TODO', 'text'=>'This is what we will do.',
        'file'=>"#{fixtures}/plain.rb", 'line'=>3, 'code'=>''
      }
    end

    test 'renders the json/label format' do
      list = JSON.parse(run.call(:format=>'json/label'))
      list.keys.sort.assert == %w{FIXME OPTIMIZE THINK TODO}
    end

    test 'renders the yaml format' do
      list = YAML.load(run.call(:format=>'yaml'))
      list.map{ |n| n['label'] }.tally.assert == {'TODO'=>4, 'FIXME'=>2, 'OPTIMIZE'=>1, 'THINK'=>1}
    end

    test 'escapes text in the html format' do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, 'x.rb'), "# TODO: Use <b> & \"quotes\".\n")
        out = run.call(:format=>'html', :paths=>[dir])
        out.assert.include?('Use &lt;b&gt; &amp; &quot;quotes&quot;.')
      end
    end

    test 'limits notes to the labels given' do
      list = JSON.parse(run.call(:format=>'json', :labels=>['FIXME']))
      list.map{ |n| n['label'] }.assert == ['FIXME', 'FIXME']
    end

    test 'leaves tags out when asked to' do
      list = JSON.parse(run.call(:format=>'json', :tags=>false))
      list.map{ |n| n['file'] }.uniq.assert == ["#{fixtures}/plain.rb", "#{fixtures}/sample.js"]
    end

    test 'renders a custom template, with the string methods' do
      Dir.mktmpdir do |dir|
        template = File.join(dir, 'custom.erb')
        File.write(template, "<%= title %>\n<% notes.each do |n| %>\n<%= n.label.indent(2) %>\n<% end %>\n")
        out = run.call(:format=>'custom', :template=>template, :labels=>['OPTIMIZE'])
        out.assert == "Developer's Notes  OPTIMIZE"
      end
    end

    test 'does not add the string methods to String' do
      run.call(:format=>'text', :context=>2)
      "".refute.respond_to?(:tabset)
    end

    test 'writes nothing when there are no notes' do
      run.call(:format=>'text', :labels=>['NONESUCH']).assert == nil
    end

    test 'names the library a format lacks' do
      DNote::Format.class_eval do
        alias_method :erb_without_fail, :erb
        define_method(:erb){ |file| raise LoadError, 'cannot load such file -- nonesuch' }
      end
      begin
        expect RuntimeError do
          run.call(:format=>'text')
        end
      ensure
        DNote::Format.class_eval do
          alias_method :erb, :erb_without_fail
          private :erb
        end
      end
    end
  end

end
