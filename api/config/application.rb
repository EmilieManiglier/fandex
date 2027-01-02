# frozen_string_literal: true

require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Fandex
  # Fandex API Application
  class Application < Rails::Application
    config.before_configuration do
      # Needed to load RunIn class before anything else
      load Rails.root.join('lib/app/run_in.rb')
      load Rails.root.join('lib/json_log_formatter.rb')
    end

    config.log_level = ENV.fetch('RAILS_LOG_LEVEL', 'info').to_sym
    config.log_tags = [:request_id]

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.0

    config.active_job.queue_adapter = :inline
    config.action_cable.mount_path = nil

    config.time_zone = 'Europe/Paris'

    # DEPRECATION WARNING:
    # `config.active_support.to_time_preserves_timezone` is deprecated and will be removed in Rails 8.2
    # config.active_support.to_time_preserves_timezone = :zone

    # Constants in lib should only be loaded once and never be unloaded.
    config.autoload_paths << Rails.root.join('lib').to_s
    config.eager_load_paths << Rails.root.join('lib').to_s

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration can go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded after loading
    # the framework and any gems in your application.

    # Only loads a smaller set of middleware suitable for API only apps.
    # Middleware like session, flash, cookies can be added back manually.
    # Skip views, helpers and assets when generating a new resource.
    config.api_only = true

    # Use cookies storage for user's authentication
    # This is needed to customize the session options such as the name.
    config.middleware.use ActionDispatch::ContentSecurityPolicy::Middleware
    config.middleware.use ActionDispatch::Cookies
    # Domain of the session and CSRF cookies, shared with the front so that SSR can forward them to the API.
    # Set it explicitly in production (e.g. ".fandex.fr"): `:all` fails on public suffixes such as onrender.com
    config.x.cookie_domain = ENV['COOKIE_DOMAIN'].presence || :all

    # Responses of the signed out visitors (see PublicCache), created at boot so that the Puma threads share it
    config.x.public_cache_store = ActiveSupport::Cache::MemoryStore.new(size: 32.megabytes)

    config.middleware.use ActionDispatch::Session::CookieStore,
                          key: "_#{ENV.fetch('APP_SESSION_KEY', '')}_session",
                          expire_after: 1.day,
                          domain: config.x.cookie_domain

    config.middleware.use ActionDispatch::Flash
    config.middleware.use Rack::MethodOverride
    config.middleware.use Rack::Attack

    config.autoload_paths << Rails.root.join('lib')

    # Load dotenv only in development or test environment
    # In Docker env variables are set in the .env.${BUILD_ENV} file
    Dotenv::Rails.load if ['Développement', 'Test'].include? ENV['SENTRY_ENV']
  end
end
