require_relative 'lib/greeter'

greeter = Greeter.new('Sam')
message = greeter.greet
puts message
