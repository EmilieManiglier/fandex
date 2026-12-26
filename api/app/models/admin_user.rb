# frozen_string_literal: true

# AdminUser is the model for active admin
class AdminUser < ApplicationRecord
  # Admin sessions stay short: the long "Remember me" session of config/initializers/devise.rb is for users only
  devise :database_authenticatable, :recoverable, :rememberable, :validatable,
         remember_for: 2.weeks, extend_remember_period: false, rememberable_options: {}

  # Defines which attributes of the AdminUser model are searchable via Ransack
  def self.ransackable_attributes(_auth_object = nil)
    ['created_at', 'email', 'id', 'remember_created_at', 'reset_password_sent_at', 'updated_at']
  end
end
