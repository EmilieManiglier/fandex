# frozen_string_literal: true

User.create!(
  firstname: 'User',
  lastname: 'Dev',
  email: 'user@fandex.fr',
  password: 'password',
  password_confirmation: 'password',
  confirmed_at: DateTime.now,
  username: 'user_dev'
)

User.create!(
  firstname: 'User',
  lastname: 'Admin',
  email: 'user-admin@fandex.fr',
  password: 'password',
  password_confirmation: 'password',
  confirmed_at: DateTime.now,
  username: 'user_admin',
  admin: true
)
