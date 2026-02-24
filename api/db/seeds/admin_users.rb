# frozen_string_literal: true

Rails.logger.info('Creating admin users')

AdminUser.create!(
  email: 'admin@fandex.fr',
  password: 'password'
)
