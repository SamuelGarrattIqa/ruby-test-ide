require 'minitest/autorun'
require_relative '../lib/weather'

class WeatherTest < Minitest::Test
  SAMPLE = {
    'current_condition' => [
      { 'temp_C' => '21', 'weatherDesc' => [{ 'value' => 'Sunny' }] }
    ]
  }.to_json

  def setup
    @weather = Weather.new
    # Stub the network edge — everything above it runs for real,
    # which is exactly what the IDE observes to learn types.
    def @weather.fetch_json(_city) = SAMPLE
  end

  def test_current_returns_the_condition_hash
    condition = @weather.current('Sydney')
    assert_instance_of Hash, condition
    assert_equal '21', condition['temp_C']
  end

  def test_summary_builds_a_readable_string
    assert_includes @weather.summary('Sydney'), 'Sunny'
    assert_includes @weather.summary('Sydney'), '21°C'
  end
end
