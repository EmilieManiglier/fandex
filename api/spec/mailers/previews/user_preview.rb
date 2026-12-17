# frozen_string_literal: true

# Preview all user emails at http://localhost:3000/rails/mailers/user
class UserPreview < ActionMailer::Preview
  def confirmation_instructions_email
    user = User.first
    DeviseMailer.confirmation_instructions(user, 'fake_token')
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
