# frozen_string_literal: true

Sentry.init do |config|
  config.dsn = ENV.fetch('SENTRY_DSN', '')
  config.environment = ENV.fetch('SENTRY_ENV', '')
  # Must match the release created in Sentry by the "Deploy to production" workflow
  # (package@version enables semver ordering)
  config.release = "fandex@#{Rails.root.join('VERSION').read.strip}"
  config.server_name = "#{ENV.fetch('WORKER', nil).present? ? '[worker]' : '[back]'} #{config.server_name}"
  config.breadcrumbs_logger = [:active_support_logger, :http_logger]
  # We don't need Sentry logs in our rails logs
  config.sdk_logger.level = Logger::WARN

  config.send_default_pii = true

  # Sentry only filters the top level keys of the request body: nested params (e.g. user[email],
  # user[password]) would be sent as is. Apply the Rails filter_parameters to the whole request data.
  config.before_send = lambda do |event, _hint|
    request = event.request
    if request
      filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
      request.data = filter.filter(request.data) if request.data.is_a?(Hash)
      request.query_string = filter.filter(request.query_string) if request.query_string.is_a?(Hash)
    end

    event
  end

  # Enable local Sentry
  config.spotlight = Rails.env.development?

  # Set tracesSampleRate to 1.0 to capture 100%
  # of transactions for performance monitoring.
  # We recommend adjusting this value in production
  # config.traces_sample_rate = 0.5
  # or
  config.traces_sampler = lambda do |context|
    return false if ENV.fetch('SENTRY_DSN', '').blank?

    # We don't want to measure performances of:
    # - container helchecks
    # - assets (js, css and ico)
    no_trace_path = '/(healthcheck|.*\.(js|css|ico)$)'
    return false if context[:transaction_context][:name].match(no_trace_path).present?

    if context[:env].present?
      # We don't want to measure performances of bots
      user_agent = context[:env]['HTTP_USER_AGENT']
      return false if user_agent.present? && user_agent.match(/bot|crawler|curl|spider|crawling/i)
    end

    ENV.fetch('SENTRY_TRACES_SAMPLE_RATE', 0.0).to_f
  end
end
