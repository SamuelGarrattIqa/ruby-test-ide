# Demonstrates learning types from unit tests:
# `fetch_json` hits the network, so the open buffer never executes it — but
# the tests mock it and exercise `current`/`summary` for real. Click
# "Learn from tests", then in another file try:
#
#   w = Weather.new
#   w.current('Sydney').     # <- completes as Hash, learned from the tests
#
# and hover `current` / `summary` to see observed argument & return types.

require 'json'
require 'rest-client'

class Weather
  API = 'https://wttr.in'

  def fetch_json(city)
    RestClient.get("#{API}/#{city}?format=j1").body
  end

  def current(city)
    data = JSON.parse(fetch_json(city))
    data.fetch('current_condition').first
  end

  # Summary of city
  # @param city [String] Name of city to summarise
  def summary(city)
    c = current(city)
    "#{city}: #{c['temp_C']}°C, #{c.dig('weatherDesc', 0, 'value')}"
  end
end
