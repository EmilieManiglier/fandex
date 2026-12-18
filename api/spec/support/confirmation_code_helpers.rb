# frozen_string_literal: true

# Reads the confirmation code from the last code email sent, as only its digest is stored.
# Other emails may follow it (e.g. the notification of an email change to the current email)
module ConfirmationCodeHelpers
  def last_confirmation_code
    subject = I18n.t('devise.mailer.confirmation_instructions.subject')
    mail = ActionMailer::Base.deliveries.rfind { |delivery| delivery.subject.end_with?(subject) }
    return unless mail

    mail.text_part.body.decoded[/\b\d{#{User::CONFIRMATION_CODE_LENGTH}}\b/o]
  end
end

RSpec.configure do |config|
  config.include ConfirmationCodeHelpers
end
