# frozen_string_literal: true

redis_options = {
  url: ENV.fetch('REDIS_URL', 'redis://localhost:6379')
}

redis_options[:password] = ENV.fetch('REDIS_PASSWORD', nil) if ENV.fetch('SENTRY_ENV', nil) != 'Développement'

Sidekiq.configure_server do |config|
  config.redis = redis_options
end

Sidekiq.configure_client do |config|
  config.redis = redis_options
end

# Cronjobs - Only load in production to avoid automatic syncs during development
schedule_file = 'config/schedule.yml'
if File.exist?(schedule_file) && Sidekiq.server? && Rails.env.production?
  Sidekiq::Cron::Job.load_from_hash(YAML.load_file(schedule_file))
end
