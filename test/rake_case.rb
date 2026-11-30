require 'lemon'
require 'ae'
require 'tmpdir'
require 'dnote/rake/dnotetask'

testcase DNote::RakeTask do

  concern "The Rake task writes and removes the notes files."

  fixtures = File.expand_path('fixtures', File.dirname(__FILE__))

  # Define the task in a Rake application of its own, and yield it.
  setup = lambda do |dir, &block|
    saved = Rake.application
    Rake.application = Rake::Application.new
    err, $stderr = $stderr, StringIO.new
    begin
      task = DNote::RakeTask.new do |t|
        t.files   = "#{fixtures}/*.rb"
        t.formats = ['index', 'md', 'text/list']
        t.output  = File.join(dir, 'notes')
      end
      block.call(task)
    ensure
      $stderr = err
      Rake.application = saved
    end
  end

  method :define do
    test 'defines the tasks' do
      Dir.mktmpdir do |dir|
        setup.call(dir) do |task|
          Rake::Task.task_defined?('dnote').assert == true
          Rake::Task.task_defined?('dnote:clobber').assert == true
          Rake::Task['clobber'].prerequisites.assert.include?('dnote:clobber')
        end
      end
    end
  end

  method :document do
    test 'writes a file for each format' do
      Dir.mktmpdir do |dir|
        setup.call(dir) do |task|
          Rake::Task['dnote'].invoke
          Dir.children(File.join(dir, 'notes')).sort.assert == %w{index.html notes.md notes.txt}
          File.read(File.join(dir, 'notes', 'notes.md')).assert.include?('A YARD todo.')
        end
      end
    end
  end

  method :clean do
    test 'removes the files' do
      Dir.mktmpdir do |dir|
        setup.call(dir) do |task|
          Rake::Task['dnote'].invoke
          task.clean
          Dir.children(File.join(dir, 'notes')).assert == []
        end
      end
    end
  end

end
