# frozen_string_literal: true

# Delivers the mails whose arguments hold personal data (e.g. the contact form messages):
# unlike the default delivery job, it does not write its arguments in the logs
class PrivateMailDeliveryJob < ActionMailer::MailDeliveryJob
  self.log_arguments = false
end
