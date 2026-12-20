# frozen_string_literal: true

# Preview all user emails at http://localhost:3000/rails/mailers/user
class UserPreview < ActionMailer::Preview
  def confirmation_instructions_email
    user = User.first
    DeviseMailer.confirmation_instructions(user, '123456')
  end

  def reconfirmation_instructions_email
    user = User.first.tap { |first_user| first_user.unconfirmed_email = 'new.email@fandex.fr' }
    DeviseMailer.confirmation_instructions(user, '123456', to: user.unconfirmed_email)
  end

  def email_changed_email
    user = User.first.tap { |first_user| first_user.unconfirmed_email = 'new.email@fandex.fr' }
    DeviseMailer.email_changed(user)
  end

  def sign_up_attempt_email
    UserMailer.sign_up_attempt(User.first)
  end

  def account_suspended_email
    comment = "Plusieurs commentaires publics enfreignent\nles conditions d'utilisation."
    UserMailer.with(email: User.first.email, username: User.first.username, comment: comment).account_suspended
  end

  def account_reactivated_email
    UserMailer.with(email: User.first.email, username: User.first.username).account_reactivated
  end

  def account_closed_email
    UserMailer.with(email: 'closed@fandex.fr', username: 'Closed').account_closed
  end

  def account_deleted_email
    UserMailer.with(email: 'deleted@fandex.fr', username: 'Deleted', comment: 'Compte créé en double.').account_deleted
  end

  def contact_message_email
    contact = {
      name: 'Jane', email: 'jane@example.com', subject: 'media_request',
      work_title: 'Solo Leveling', message: "Bonjour,\nPourriez-vous ajouter ce manhwa ?"
    }
    ContactMailer.with(contact: contact, user: User.first).new_message
  end

  def reset_password_instructions_email
    user = User.first
    DeviseMailer.reset_password_instructions(user, 'fake_token')
  end

  def invitation_instructions_email
    user = User.first
    DeviseMailer.invitation_instructions(user, 'fake_token')
  end

  def admin_user_reset_password_instructions_email
    admin_user = AdminUser.first
    DeviseMailer.reset_password_instructions(admin_user, 'fake_token')
  end
end
