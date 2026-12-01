# frozen_string_literal: true

# Search suggestions are requested while typing: generous limit, but protects the database from abuse.
# Configurable so that specs can use a small value.
Rails.application.config.x.works_suggestions_throttle_limit = 120

module Rack
  # Throttle password reset attempts to 5 per hour per IP address
  class Attack
    throttle('password_reset/ip', limit: 5, period: 1.hour) do |req|
      req.ip if req.path == '/api/v1/users/password' && req.post?
    end

    throttle('works_suggestions/ip', limit: ->(_req) { Rails.application.config.x.works_suggestions_throttle_limit },
                                     period: 1.minute) do |req|
      req.ip if req.path == '/api/v1/works/suggestions' && req.get?
    end

    self.throttled_responder = lambda do |request|
      message = case request.env['rack.attack.matched']
                when 'password_reset/ip' then 'Too many password reset attempts. Please try again later.'
                when 'works_suggestions/ip' then 'Too many search requests. Please try again later.'
                else 'Too many requests. Please try again later.'
                end

      [
        429, # Too Many Requests
        { 'Content-Type' => 'application/json' },
        [{ error: message }.to_json]
      ]
    end
  end
end
