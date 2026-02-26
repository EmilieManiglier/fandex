# frozen_string_literal: true

# The List model represents a user's list of seasons.
# It belongs to a user and has many seasons through user season entries.
# A list is uniquely identified by its slug within a user.
class List < ApplicationRecord
  belongs_to :user

  has_many :user_season_entries, dependent: :destroy
  has_many :seasons, through: :user_season_entries

  validates :name, :slug, presence: true
  validates :slug, uniqueness: { scope: :user_id }

  before_validation :generate_slug, if: -> { slug.blank? }

  private

  def generate_slug
    self.slug = name.parameterize
  end
end
