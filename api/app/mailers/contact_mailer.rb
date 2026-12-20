# frozen_string_literal: true

# Messages of the contact form, sent to the Fandex contact mailbox
class ContactMailer < ApplicationMailer
  # The arguments hold the email and the message of the author: they must not be logged
  self.delivery_job = PrivateMailDeliveryJob

  # contact: the ContactMessage attributes (a plain hash, so that the mail can be sent in the background)
  # user: the signed in author, if any
  def new_message
    @contact = params[:contact].symbolize_keys
    @user = params[:user]
    @subject_label = t("mailer.contact_message.subjects.#{@contact[:subject]}")
    @details = details

    mail(
      to: MailerHelper.contact_email,
      # Answering the mail writes straight to the author
      reply_to: email_address_with_name(@contact[:email], @contact[:name]),
      subject: t('mailer.contact_message.subject', subject: @subject_label, name: @contact[:name])
    )
  end

  private

  # Label and value of each information displayed above the message
  def details
    [
      [t('mailer.contact_message.subject_label'), @subject_label],
      (@contact[:work_title].present? ? [t('mailer.contact_message.work_title'), @contact[:work_title]] : nil),
      [t('mailer.contact_message.name'), @contact[:name]],
      [t('mailer.contact_message.email'), @contact[:email]],
      [t('mailer.contact_message.account'), account]
    ].compact
  end

  def account
    @user ? "#{@user.username} (#{@user.email})" : t('mailer.contact_message.no_account')
  end
end
