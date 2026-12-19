# frozen_string_literal: true

require 'active_support/core_ext/integer/time'

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Ensures that a master key has been made available in either ENV["RAILS_MASTER_KEY"]
  # or in config/master.key. This key is used to decrypt credentials (and other encrypted files).
  config.require_master_key = false

  # Cache assets for far-future expiry since they are all digest stamped.
  # Disable serving static files from the `/public` folder by default since
  # Apache or NGINX already handles this.
  config.public_file_server.enabled = ENV.fetch('RAILS_SERVE_STATIC_FILES', nil).present?

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :r2
  config.force_ssl = true

  # Add prefix to active storage routes
  config.active_storage.routes_prefix = '/api/v1'

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  # config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  # config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [:request_id]
  # Written at once rather than buffered: a piped STDOUT (e.g. GitHub Actions) is buffered by Ruby,
  # and the logs not flushed yet are lost when a task is killed (timeout, cancellation)
  $stdout.sync = true
  config.logger   = ActiveSupport::TaggedLogging.logger($stdout)

  # Change to "debug" to log everything (including potentially personally-identifiable information!)
  config.log_level = ENV.fetch('RAILS_LOG_LEVEL', 'info')

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = '/healthcheck'

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Database-backed cache shared by all processes and instances (required for Rack::Attack counters).
  config.cache_store = :solid_cache_store

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :async

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Set host to be used by links generated in mailer templates.
  config.action_mailer.default_url_options = { host: ENV.fetch('WEB_BASE_URL', nil) }
  config.action_mailer.asset_host = ENV.fetch('WEB_BASE_URL', nil)

  # Send emails through Mailjet (credentials are set in config/initializers/mailjet.rb)
  # :mailjet_api uses the Send API v3.1 (:mailjet would use the SMTP relay)
  config.action_mailer.delivery_method = :mailjet_api
  # Open/click tracking relies on tracking pixels and rewritten links, which require consent (CNIL)
  config.action_mailer.mailjet_api_settings = { TrackOpens: 'disabled', TrackClicks: 'disabled' }

  # Specify outgoing SMTP server. Remember to add smtp/* credentials via rails credentials:edit.
  # config.action_mailer.smtp_settings = {
  #   user_name: Rails.application.credentials.dig(:smtp, :user_name),
  #   password: Rails.application.credentials.dig(:smtp, :password),
  #   address: "smtp.example.com",
  #   port: 587,
  #   authentication: :plain
  # }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [:id]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }

  # Fallback: allow render.com domains
  config.hosts << /.*\.onrender\.com/
  # Custom domain and its subdomains (admin.fandex.fr, api.fandex.fr)
  config.hosts << '.fandex.fr'

  # Raise errors in case of n+1 queries
  config.active_record.strict_loading_by_default = true
  config.active_record.action_on_strict_loading_violation = :log

  # Route URLs (ActiveStorage blobs included) point to the API, whose host differs from the front app one
  Rails.application.routes.default_url_options[:host] =
    ENV['API_BASE_URL'].presence || ENV.fetch('RENDER_EXTERNAL_URL', nil)
end
