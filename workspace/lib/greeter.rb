# Edit this class, save, and completions in main.rb update on the
# next keystroke — the runtime is the single source of truth.
class Greeter
  attr_reader :name

  def initialize(name)
    @name = name
  end

  def greet(punctuation = '!')
    "Hello, #{name}#{punctuation}"
  end

  def hi()
    'Hello'
  end
end

g = Greeter.new('Sam')
puts g.greet
