# frozen_string_literal: true

# MailerHelper
module MailerHelper
  def default_from(mail)
    from = "#{ENV.fetch('NO_REPLY_EMAIL_NAME',
                        'Fandex API')} <#{ENV.fetch('NO_REPLY_EMAIL', 'do_not_reply@fandex.fr')}>"

    mail.from = from
  end

  def prefix_mail_title_with_app_env(mail)
    mail.subject = "[#{ENV.fetch('SENTRY_ENV')}] #{mail.subject}" unless App::RunIn::PRODUCTION
  end
end
