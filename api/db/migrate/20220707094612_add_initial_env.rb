# frozen_string_literal: true

# Guard migration to prevent deploying without the inital environment variables set
class AddInitialEnv < ActiveRecord::Migration[8.0]
  def change
    return unless App::RunIn::STAGING || App::RunIn::PRODUCTION

    initial_env = [
      'RAILS_ENV',
      'SECRET_KEY_BASE',
      'RAILS_LOG_LEVEL',
      'WEB_BASE_URL',
      'SENTRY_ENV',
      'SENTRY_DSN',
      'SENTRY_TRACES_SAMPLE_RATE',
      'NO_REPLY_EMAIL',
      'NO_REPLY_EMAIL_NAME',
      'MAILJET_API_KEY',
      'MAILJET_SECRET_KEY',
      'APP_SESSION_KEY',
      'POSTGRES_USER',
      'POSTGRES_PASSWORD',
      'POSTGRES_DB',
      'POSTGRES_HOST',
      'LANGUAGE',
      'LC_ALL',
      'COVERBAND_REDIS_URL',
      'COVERBAND_REDIS_PASSWORD',
      'REDIS_URL',
      'REDIS_PASSWORD',
      'REDIS_URL_WITH_PASSWORD'
    ]

    initial_env.each do |env_variable|
      raise if ENV.fetch(env_variable, '').blank? && Rails.logger.error("Missing Env Variable: #{env_variable}")
    end
  end
end
