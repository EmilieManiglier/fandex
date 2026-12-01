# frozen_string_literal: true

module Rack
  # Throttle password reset attempts to 5 per hour per IP address
  class Attack
    throttle('password_reset/ip', limit: 5, period: 1.hour) do |req|
      req.ip if req.path == '/api/v1/users/password' && req.post?
    end

    # Search suggestions are requested while typing: generous limit, but protects the database from abuse
    throttle('works_suggestions/ip', limit: 120, period: 1.minute) do |req|
      req.ip if req.path == '/api/v1/works/suggestions' && req.get?
    end

    THROTTLE_MESSAGES = {
      'password_reset/ip' => 'Too many password reset attempts. Please try again later.',
      'works_suggestions/ip' => 'Too many search requests. Please try again later.'
    }.freeze

    self.throttled_responder = lambda do |request|
      message = THROTTLE_MESSAGES.fetch(request.env['rack.attack.matched'],
                                        'Too many requests. Please try again later.')

      [
        429, # Too Many Requests
        { 'Content-Type' => 'application/json' },
        [{ error: message }.to_json]
      ]
    end
  end
end
