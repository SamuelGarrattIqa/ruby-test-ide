# frozen_string_literal: true

# ruby-test-ide: a browser IDE for Ruby whose intelligence comes from
# runtime reflection — code is evaluated in sandboxed workers and live
# objects are asked what they can do — plus argument/return types observed
# while your unit tests run.
#
#   RubyTestIDE.start(port: 3000)   # serves ENV['RUBY_TEST_IDE_WORKSPACE']
#                                   # (or the current directory)

require_relative 'ruby_test_ide/version'
require_relative 'ruby_test_ide/server'
