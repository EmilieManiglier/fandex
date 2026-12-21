# frozen_string_literal: true

# Delivers the mails whose arguments hold personal data (e.g. the contact form messages):
# unlike the default delivery job, it does not write its arguments in the logs
class PrivateMailDeliveryJob < ActionMailer::MailDeliveryJob
  self.log_arguments = false

  # A record given to the mail (e.g. a comment report) may be deleted before it is sent: there is nothing left to tell
  discard_on ActiveJob::DeserializationError
end
