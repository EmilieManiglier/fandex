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
  has_many :work_ratings, dependent: :destroy
  has_many :work_progresses, dependent: :destroy
  has_many :comments, dependent: :destroy

  has_one_attached :avatar_image

  MAX_AVATAR_SIZE = 2.megabytes

  validates :email, presence: true, uniqueness: true, format: { with: /\A[^@\s]+@([^@\s]+\.)+[^@\s]+\z/ }
  validates :username, presence: true,
                       uniqueness: true,
                       length: { minimum: 3, maximum: 30 }
  validate :avatar_image_content_type
  validate :avatar_image_size

  after_create :create_default_lists

  def favorites_list
    lists.find_by(slug: List::FAVORITES_SLUG, is_auto_list: true)
  end

  # Returns the avatar URL: uploaded image takes priority over the legacy avatar string
  def avatar_url
    return Rails.application.routes.url_helpers.rails_blob_url(avatar_image) if avatar_image.attached?

    avatar
  end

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

  private

  def create_default_lists
    List::DEFAULT_LISTS.each do |slug, name|
      lists.create!(name: name, slug: slug, is_auto_list: true, is_public: false)
    end
  end

  def avatar_image_content_type
    return unless avatar_image.attached?

    errors.add(:avatar_image, 'doit être une image') unless avatar_image.content_type.start_with?('image/')
  end

  def avatar_image_size
    return unless avatar_image.attached?
    return if avatar_image.byte_size <= MAX_AVATAR_SIZE

    errors.add(:avatar_image, "doit faire moins de #{MAX_AVATAR_SIZE / 1.megabyte} Mo")
  end
end
