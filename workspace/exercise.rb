require_relative 'lib/weather'
w = Weather.new
def w.fetch_json(_c) = '{"current_condition":[{"temp_C":"9","weatherDesc":[{"value":"Rain"}]}]}'
puts w.summary('Oslo')
