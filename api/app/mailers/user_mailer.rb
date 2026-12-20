# frozen_string_literal: true

# Account notices which are not Devise ones
class UserMailer < ApplicationMailer
  self.delivery_job = PrivateMailDeliveryJob

  # Account notices (see User#send_account_notice) are given the email and username of the user,
  # who may be deleted, and the comment of the admin if any
  before_action :assign_account_notice,
                only: [:account_suspended, :account_reactivated, :account_deleted, :account_closed]

  # Someone signed up with the email of this account (see User#handle_sign_up_attempt)
  def sign_up_attempt(user)
    @user = user
    mail(to: user.email, subject: t('mailer.sign_up_attempt.subject'))
  end

  def account_suspended
    mail(to: params[:email], subject: t('mailer.account_suspended.subject'))
  end

  def account_reactivated
    mail(to: params[:email], subject: t('mailer.account_reactivated.subject'))
  end

  def account_deleted
    mail(to: params[:email], subject: t('mailer.account_deleted.subject'))
  end

  def account_closed
    mail(to: params[:email], subject: t('mailer.account_closed.subject'))
  end

  private

  def assign_account_notice
    @username = params[:username]
    @comment = params[:comment]
  end
end
