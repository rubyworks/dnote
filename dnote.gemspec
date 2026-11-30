require_relative 'lib/dnote/version'

Gem::Specification.new do |s|
  s.name        = 'dnote'
  s.version     = DNote::VERSION
  s.summary     = "Extract developer's notes from source code"
  s.description = "DNote makes it easy to extract developer's notes from source " \
                  "code, and supports almost any language."

  s.authors  = ['Trans']
  s.email    = ['transfire@gmail.com']
  s.homepage = 'https://github.com/rubyworks/dnote'
  s.license  = 'BSD-2-Clause'

  s.metadata = {
    'source_code_uri'   => 'https://github.com/rubyworks/dnote',
    'bug_tracker_uri'   => 'https://github.com/rubyworks/dnote/issues',
    'changelog_uri'     => 'https://github.com/rubyworks/dnote/blob/master/HISTORY.rdoc',
    'documentation_uri' => 'https://rubydoc.info/gems/dnote'
  }

  s.required_ruby_version = '>= 3.1'

  s.files         = Dir['lib/**/*.rb', 'lib/**/*.erb', 'bin/*', 'README.rdoc', 'HISTORY.rdoc', 'COPYING.rdoc']
  s.bindir        = 'bin'
  s.executables   = ['dnote']
  s.require_paths = ['lib']

  s.add_development_dependency 'rake', '>= 13'
  s.add_development_dependency 'rubytest', '>= 0.11.1'
  s.add_development_dependency 'lemon', '>= 0.9.4'
  s.add_development_dependency 'ae', '>= 1.9'
end
