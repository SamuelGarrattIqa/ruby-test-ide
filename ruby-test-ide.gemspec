# frozen_string_literal: true

require_relative 'lib/ruby_test_ide/version'

Gem::Specification.new do |spec|
  spec.name = 'ruby-test-ide'
  spec.version = RubyTestIDE::VERSION
  spec.authors = ['Samuel Garratt']
  spec.email = ['samuel.garratt@sentify.co']

  spec.summary = 'A browser IDE for Ruby powered by runtime reflection and types observed from your unit tests.'
  spec.description = <<~DESC
    ruby-test-ide serves a browser IDE for any Ruby project. Note: Still a work in progress
    Instead of static analysis or type-annotation files, it evaluates your code in sandboxed
    workers and asks the live objects what they can do (irb-style completion,
    hover docs via ri, per-line debugger annotations, go-to-definition from
    Method#source_location). For code paths the buffer can't safely execute —
    network calls, mocked edges — it runs your test suite (any framework, via
    .ruby_ide.yaml) with a TracePoint observer preloaded and learns the
    argument/return types your code really used.
  DESC

  # TODO: point at the real repository before releasing.
  spec.homepage = 'https://rubygems.org/gems/ruby-test-ide'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.2'

  spec.metadata['rubygems_mfa_required'] = 'true'

  # No git dependency here: the file list is a plain glob so `rake build`
  # works before the first commit. Includes lib/ruby_test_ide/public/vendor —
  # Monaco is vendored (MIT-licensed, its own LICENSE ships alongside) so the
  # IDE works with no internet access beyond the initial `gem install`.
  spec.files = Dir['lib/**/*', 'exe/*', 'README.md', 'LICENSE.txt']
  spec.bindir = 'exe'
  spec.executables = ['ruby-test-ide']
  spec.require_paths = ['lib']

  # Zero runtime dependencies — TCPServer, RDoc/ri, TracePoint are stdlib.
end
