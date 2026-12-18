# frozen_string_literal: true

# MailerHelper
module MailerHelper
  def self.sender
    # Quotes the display name, which may contain special characters such as "[Test] Fandex"
    ActionMailer::Base.email_address_with_name(
      ENV.fetch('NO_REPLY_EMAIL', 'no-reply@fandex.fr'),
      ENV.fetch('NO_REPLY_EMAIL_NAME', 'Fandex')
    )
  end

  def self.contact_email
    ENV.fetch('CONTACT_EMAIL', 'contact@fandex.fr')
  end

  def default_from(mail)
    mail.from = MailerHelper.sender
  end

  def prefix_mail_title_with_app_env(mail)
    mail.subject = "[#{ENV.fetch('SENTRY_ENV')}] #{mail.subject}" unless App::RunIn::PRODUCTION
  end
end
