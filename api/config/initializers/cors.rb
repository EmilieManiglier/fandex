# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Avoid CORS issues when API is called from the frontend app.
# Handle Cross-Origin Resource Sharing (CORS) in order to accept cross-origin AJAX requests.

# Read more: https://github.com/cyu/rack-cors

front_origins = case ENV.fetch('SENTRY_ENV', nil)
                when 'Développement'
                  [
                    'http://localhost:5200',
                    %r{http://192\.168\.[0-9]{3}\.[0-9]{3}}
                  ]
                when 'Recette'
                  [
                    'https://recette.fandex.fr'
                  ]
                when 'Production'
                  [
                    'https://fandex.fr',
                    # Cloudflare Pages
                    /.*\.pages\.dev\z/
                  ]
                else
                  []
                end

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins front_origins

    resource '/static/*', headers: :any, methods: :get

    resource '/api/v1/*',
             headers: :any,
             expose: ['Set-Cookie'],
             methods: [:get, :post, :put, :patch, :delete, :options, :head],
             credentials: true
  end
end
