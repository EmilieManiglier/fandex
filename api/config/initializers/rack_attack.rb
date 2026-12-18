# frozen_string_literal: true

# Search suggestions are requested while typing: generous limit, but protects the database from abuse.
# Configurable so that specs can use a small value.
Rails.application.config.x.works_suggestions_throttle_limit = 120
# The catalogue filters request the facets on each change: each request runs several counting queries.
Rails.application.config.x.works_facets_throttle_limit = 120

module Rack
  # Throttle password reset attempts to 5 per hour per IP address
  class Attack
    throttle('password_reset/ip', limit: 5, period: 1.hour) do |req|
      req.ip if req.path == '/api/v1/users/password' && req.post?
    end

    # Throttle sign ups to 10 per hour per IP address: slows down the creation of accounts in bulk,
    # and the attempts to find out which emails are registered
    throttle('sign_up/ip', limit: 10, period: 1.hour) do |req|
      req.ip if req.path == '/api/v1/users/sign_up' && req.post?
    end

    # Every request form running WorksController#suggestions: GET and HEAD (Rails routes HEAD to GET actions),
    # with or without a format suffix (the route rejects suffixes, but the throttle must not depend on it).
    # Rack::Attack already normalizes the path like the router (trailing and duplicate slashes).
    works_suggestions_path = %r{\A/api/v1/works/suggestions(?:\.[^/]+)?\z}
    throttle('works_suggestions/ip', limit: ->(_req) { Rails.application.config.x.works_suggestions_throttle_limit },
                                     period: 1.minute) do |req|
      req.ip if (req.get? || req.head?) && req.path.match?(works_suggestions_path)
    end

    # Same request forms as the suggestions: GET and HEAD, with or without a format suffix
    works_facets_path = %r{\A/api/v1/works/facets(?:\.[^/]+)?\z}
    throttle('works_facets/ip', limit: ->(_req) { Rails.application.config.x.works_facets_throttle_limit },
                                period: 1.minute) do |req|
      req.ip if (req.get? || req.head?) && req.path.match?(works_facets_path)
    end

    self.throttled_responder = lambda do |request|
      message = case request.env['rack.attack.matched']
                when 'password_reset/ip' then 'Too many password reset attempts. Please try again later.'
                when 'sign_up/ip' then 'Too many sign up attempts. Please try again later.'
                when 'works_suggestions/ip' then 'Too many search requests. Please try again later.'
                when 'works_facets/ip' then 'Too many filter requests. Please try again later.'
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
