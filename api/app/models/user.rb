# frozen_string_literal: true

# User model
class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable and :omniauthable
  devise :database_authenticatable, :invitable,
         :recoverable, :registerable, :rememberable, :trackable, :validatable

  has_many :user_terms, dependent: :destroy
  has_many :terms, through: :user_terms
  has_many :lists, dependent: :destroy
  has_many :user_season_entries, dependent: :destroy
  has_many :ratings, dependent: :destroy

  validates :email, presence: true, uniqueness: true, format: { with: /\A[^@\s]+@([^@\s]+\.)+[^@\s]+\z/ }
  validates :username, presence: true,
                       uniqueness: true,
                       format: { with: /\A[a-zA-Z0-9_]+\z/ },
                       length: { minimum: 3, maximum: 30 }

  def to_json(_arg = nil)
    # Tell Devise to use our custom user serializer
    UserSerializer.render(self)
  end

  def status
    confirmed_at.present? ? :active : :invited
  end

  def self.ransackable_attributes(_auth_object = nil)
    ['email', 'username', 'current_sign_in_at', 'created_at']
  end
end
