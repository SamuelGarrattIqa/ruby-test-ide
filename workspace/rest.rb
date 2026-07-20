require 'rest-client'

response = RestClient.get('https://google.com')
puts response.body
