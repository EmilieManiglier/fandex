# frozen_string_literal: true

require 'webmock/rspec'

if Rails.env.test?
  if ENV['CI']
    WebMock.disable_net_connect!(allow: /(.*)(pdf)(.*)/)
  else
    WebMock.disable_net_connect!(allow_localhost: true)
  end
end

RSpec.configure do |config|
  config.before do
    stub_request(:post, %r{/pdf$}).to_return(status: 200, body: '<html>Fake webpage</html', headers: {})
  end
end
