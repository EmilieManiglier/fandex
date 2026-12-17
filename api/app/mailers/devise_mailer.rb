# frozen_string_literal: true

# Devise mailer
class DeviseMailer < Devise::Mailer
  include MailerConcern

  # Back-office admins reset their password on ActiveAdmin, not on the front app
  def reset_password_instructions(record, token, opts = {})
    template_opts = record.is_a?(AdminUser) ? { template_path: 'devise/mailer/admin_user' } : {}

    super(record, token, opts.merge(template_opts))
  end
end
