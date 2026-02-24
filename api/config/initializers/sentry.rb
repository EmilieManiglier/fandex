# frozen_string_literal: true

Sentry.init do |config|
  config.dsn = ENV.fetch('SENTRY_DSN', '')
  config.environment = ENV.fetch('SENTRY_ENV', '')
  config.server_name = "#{ENV.fetch('WORKER', nil).present? ? '[worker]' : '[back]'} #{config.server_name}"
  config.breadcrumbs_logger = [:active_support_logger, :http_logger]
  # We don't need Sentry logs in our rails logs
  config.sdk_logger.level = Logger::WARN

  config.send_default_pii = true

  # Enable local Sentry
  config.spotlight = Rails.env.development?

  # Set tracesSampleRate to 1.0 to capture 100%
  # of transactions for performance monitoring.
  # We recommend adjusting this value in production
  # config.traces_sample_rate = 0.5
  # or
  config.traces_sampler = lambda do |context|
    return false if ENV.fetch('SENTRY_DSN').blank?

    # We don't want to measure performances of:
    # - container helchecks
    # - assets (js, css and ico)
    # - sidekiq requests
    # - coverage requests by Coverband
    no_trace_path = '/(healthcheck|.*\.(js|css|ico)$|sidekiq\/.*|coverage.*)'
    return false if context[:transaction_context][:name].match(no_trace_path).present?

    if context[:env].present?
      # We don't want to measure performances of bots
      user_agent = context[:env]['HTTP_USER_AGENT']
      return false if user_agent.present? && user_agent.match(/bot|crawler|curl|spider|crawling/i)
    end

    ENV.fetch('SENTRY_TRACES_SAMPLE_RATE', 0.0).to_f
  end
end
