require_relative '../lib/greeter'

RSpec.describe "Greet" do
    it "greets the world" do
        greeter = Greeter.new('Tester')
        expect(greeter.greet).to eq('Hello, Tester!')
    end
end