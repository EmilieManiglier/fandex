# frozen_string_literal: true

# Mails are sent in the background (see User#send_devise_notification): specs deliver them right away,
# while the other jobs stay enqueued for the specs checking them
RSpec.configure do |config|
  config.include ActiveJob::TestHelper

  config.around do |example|
    perform_enqueued_jobs(only: [ActionMailer::MailDeliveryJob, PrivateMailDeliveryJob]) { example.run }
  end
end
