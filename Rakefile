# frozen_string_literal: true

require 'bundler/gem_tasks' # rake build / install / release
require 'rake/testtask'

Rake::TestTask.new(:test) do |t|
  t.libs << 'test' << 'lib'
  t.pattern = 'test/**/*_test.rb'
  t.warning = false
end

desc 'Run the browser end-to-end suite (needs node + playwright)'
task :e2e do
  sh 'npx playwright test --project=chromium'
end

task default: :test
