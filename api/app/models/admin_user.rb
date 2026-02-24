# frozen_string_literal: true

# AdminUser is the model for active admin
class AdminUser < ApplicationRecord
  devise :database_authenticatable, :recoverable, :rememberable, :validatable

  # Defines which attributes of the AdminUser model are searchable via Ransack
  def self.ransackable_attributes(_auth_object = nil)
    ['created_at', 'email', 'id', 'remember_created_at', 'reset_password_sent_at', 'updated_at']
  end
end
