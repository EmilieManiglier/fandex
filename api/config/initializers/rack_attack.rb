# frozen_string_literal: true

module Rack
  # Throttle password reset attempts to 5 per hour per IP address
  class Attack
    throttle('password_reset/ip', limit: 5, period: 1.hour) do |req|
      req.ip if req.path == '/api/v1/users/password' && req.post?
    end

    self.throttled_responder = lambda do |_env|
      [
        429, # Too Many Requests
        { 'Content-Type' => 'application/json' },
        [{ error: 'Too many password reset attempts. Please try again later.' }.to_json]
      ]
    end
  end
end
