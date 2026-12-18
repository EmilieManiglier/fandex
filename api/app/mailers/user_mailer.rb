# frozen_string_literal: true

# Account notices which are not Devise ones
class UserMailer < ApplicationMailer
  # Someone signed up with the email of this account (see User#handle_sign_up_attempt)
  def sign_up_attempt(user)
    @user = user
    mail(to: user.email, subject: t('mailer.sign_up_attempt.subject'))
  end
end
