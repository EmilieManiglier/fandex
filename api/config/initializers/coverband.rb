# frozen_string_literal: true

Coverband.configure do |config|
  uri = URI.parse(ENV.fetch('COVERBAND_REDIS_URL', 'redis://localhost:6379'))

  redis_options = {
    host: uri.host,
    port: uri.port
  }

  if ENV.fetch('COVERBAND_REDIS_PASSWORD', nil).present?
    redis_options[:password] = ENV.fetch('COVERBAND_REDIS_PASSWORD')
  end

  config.store = Coverband::Adapters::RedisStore.new(Redis.new(redis_options))

  config.logger = Rails.logger

  # config options false, true. (defaults to false)
  # true and debug can give helpful and interesting code usage information
  # and is safe to use if one is investigating issues in production, but it will slightly
  # hit perf.
  config.verbose = Rails.env.development?

  # default false. button at the top of the web interface which clears all data
  config.web_enable_clear = true

  # default false. Experimental support for tracking view layer tracking.
  # Does not track line-level usage, only indicates if an entire file
  # is used or not.
  config.track_views = true

  # Help not having all server report coverage at the same time (unit: seconds)
  config.reporting_wiggle = 60

  # List of ignored files. We know they are valuable.
  config.ignore += [
    'config/application.rb',
    'config/boot.rb',
    'config/puma.rb',
    'config/schedule.rb',
    'bin/*',
    'config/environments/*',
    'lib/tasks/*'
  ]
end

Coverband.start if ENV['COVERBAND_DISABLE_AUTO_START'].blank?
