# Files here are real: open them from the sidebar, edit, save with Cmd+S.
# require_relative works — and so does reflection ACROSS files:
# type  greeter.  below and methods from lib/greeter.rb appear.

require_relative 'lib/greeter'
require_relative 'lib/weather'

greeter = Greeter.new('Sam')
message = greeter.greet
puts message
greeter.hi

w = Weather.new
puts w.summary('London').start_with?("Lon")
