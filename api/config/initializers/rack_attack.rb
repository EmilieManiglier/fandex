# frozen_string_literal: true

# Search suggestions are requested while typing: generous limit, but protects the database from abuse.
# Configurable so that specs can use a small value.
Rails.application.config.x.works_suggestions_throttle_limit = 120
# The catalogue filters request the facets on each change: each request runs several counting queries.
Rails.application.config.x.works_facets_throttle_limit = 120
# The keywords filter requests its options while typing: each request groups the keywords of the catalogue.
Rails.application.config.x.works_keywords_throttle_limit = 120
# A person found by the slug of their name loads the cast of the works holding it.
Rails.application.config.x.people_throttle_limit = 60

module Rack
  # Throttles of the API endpoints that are costly or open to abuse
  class Attack
    # The routes accept a format suffix (e.g. /sign_up.json): the throttles must match it too,
    # otherwise it bypasses them. Rack::Attack already normalizes trailing and duplicate slashes.
    # Throttle password reset attempts to 5 per hour per IP address
    password_reset_path = %r{\A/api/v1/users/password(?:\.[^/]+)?\z}
    throttle('password_reset/ip', limit: 5, period: 1.hour) do |req|
      req.ip if req.post? && req.path.match?(password_reset_path)
    end

    # Throttle sign in attempts to 10 per minute per IP address: slows down the password guessing,
    # the remembered sessions making a stolen account usable for a long time
    sign_in_path = %r{\A/api/v1/users/sign_in(?:\.[^/]+)?\z}
    throttle('sign_in/ip', limit: 10, period: 1.minute) do |req|
      req.ip if req.post? && req.path.match?(sign_in_path)
    end

    # Throttle sign ups to 10 per hour per IP address: slows down the creation of accounts in bulk,
    # and the attempts to find out which emails are registered
    sign_up_path = %r{\A/api/v1/users/sign_up(?:\.[^/]+)?\z}
    throttle('sign_up/ip', limit: 10, period: 1.hour) do |req|
      req.ip if req.post? && req.path.match?(sign_up_path)
    end

    # Throttle the confirmation codes sent to 10 per hour per IP address: each one sends an email
    confirmation_path = %r{\A/api/v1/users/confirmation(?:\.[^/]+)?\z}
    throttle('confirmation_resend/ip', limit: 10, period: 1.hour) do |req|
      req.ip if req.post? && req.path.match?(confirmation_path)
    end

    # Throttle the confirmation code attempts to 20 per hour per IP address: the code is short,
    # this completes the limit of attempts per code (see ConfirmableByCode)
    throttle('confirmation/ip', limit: 20, period: 1.hour) do |req|
      req.ip if (req.put? || req.patch?) && req.path.match?(confirmation_path)
    end

    # Throttle contact messages to 5 per hour per IP address: each one sends an email to the contact mailbox
    contact_messages_path = %r{\A/api/v1/contact_messages(?:\.[^/]+)?\z}
    throttle('contact_messages/ip', limit: 5, period: 1.hour) do |req|
      req.ip if req.post? && req.path.match?(contact_messages_path)
    end

    # Throttle new comments to 20 per 10 minutes per IP address: the public ones are read by every visitor
    comments_path = %r{\A/api/v1/works/[^/]+/comments(?:\.[^/]+)?\z}
    throttle('comments/ip', limit: 20, period: 10.minutes) do |req|
      req.ip if req.post? && req.path.match?(comments_path)
    end

    # Throttle comment reports to 10 per hour per IP address: each one sends an email to the contact mailbox
    comment_report_path = %r{\A/api/v1/works/[^/]+/comments/[^/]+/report(?:\.[^/]+)?\z}
    throttle('comment_reports/ip', limit: 10, period: 1.hour) do |req|
      req.ip if req.post? && req.path.match?(comment_report_path)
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

    # Same request forms as the suggestions: GET and HEAD, with or without a format suffix
    works_keywords_path = %r{\A/api/v1/works/keywords(?:\.[^/]+)?\z}
    throttle('works_keywords/ip', limit: ->(_req) { Rails.application.config.x.works_keywords_throttle_limit },
                                  period: 1.minute) do |req|
      req.ip if (req.get? || req.head?) && req.path.match?(works_keywords_path)
    end

    # Same request forms as the suggestions: GET and HEAD, with or without a format suffix
    people_path = %r{\A/api/v1/people/[^/]+\z}
    throttle('people/ip', limit: ->(_req) { Rails.application.config.x.people_throttle_limit },
                          period: 1.minute) do |req|
      req.ip if (req.get? || req.head?) && req.path.match?(people_path)
    end

    # Throttle the personal data exports to 10 per hour per IP address: each one loads all the data of the user
    data_export_path = %r{\A/api/v1/data_export(?:\.[^/]+)?\z}
    throttle('data_export/ip', limit: 10, period: 1.hour) do |req|
      req.ip if (req.get? || req.head?) && req.path.match?(data_export_path)
    end

    # Throttle account deletions to 10 per hour per IP address: each attempt checks the password
    account_path = %r{\A/api/v1/users(?:\.[^/]+)?\z}
    throttle('account_deletion/ip', limit: 10, period: 1.hour) do |req|
      req.ip if req.delete? && req.path.match?(account_path)
    end

    self.throttled_responder = lambda do |request|
      message = case request.env['rack.attack.matched']
                when 'password_reset/ip' then 'Too many password reset attempts. Please try again later.'
                when 'sign_in/ip' then 'Too many sign in attempts. Please try again later.'
                when 'sign_up/ip' then 'Too many sign up attempts. Please try again later.'
                when 'confirmation_resend/ip' then 'Too many confirmation codes requested. Please try again later.'
                when 'confirmation/ip' then 'Too many confirmation attempts. Please try again later.'
                when 'contact_messages/ip' then 'Too many contact messages sent. Please try again later.'
                when 'comments/ip' then 'Too many comments sent. Please try again later.'
                when 'comment_reports/ip' then 'Too many comment reports sent. Please try again later.'
                when 'works_suggestions/ip' then 'Too many search requests. Please try again later.'
                when 'works_facets/ip' then 'Too many filter requests. Please try again later.'
                when 'people/ip' then 'Too many person requests. Please try again later.'
                when 'data_export/ip' then 'Too many data exports. Please try again later.'
                when 'account_deletion/ip' then 'Too many account deletion attempts. Please try again later.'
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
