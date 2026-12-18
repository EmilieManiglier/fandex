# frozen_string_literal: true

Mailjet.configure do |config|
  config.api_key = ENV.fetch('MAILJET_API_KEY', nil)
  config.secret_key = ENV.fetch('MAILJET_SECRET_KEY', nil)
  config.default_from = ENV.fetch('NO_REPLY_EMAIL', nil)
  # v3.1 only exposes the Send API, which is the only endpoint used through ActionMailer
  config.api_version = 'v3.1'
end
