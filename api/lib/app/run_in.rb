# frozen_string_literal: true

module App
  # Get the environment the app is running in
  class RunIn
    DEVELOPMENT = ENV['SENTRY_ENV'] == 'Développement'
    TEST = ENV['SENTRY_ENV'] == 'Test'
    JENKINS = ENV['SENTRY_ENV'] == 'Jenkins'
    STAGING = ENV['SENTRY_ENV'] == 'Recette'
    PRODUCTION = ENV['SENTRY_ENV'] == 'Production'

    def self.guess
      ENV.fetch('SENTRY_ENV', 'no_set')
    end
  end
end
