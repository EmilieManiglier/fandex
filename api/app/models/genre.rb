# frozen_string_literal: true

# The Genre model represents a category/genre for works (Action, Comedy, Drama, etc.)
# Genres can be imported from TMDB or created manually.
class Genre < ApplicationRecord
  has_many :work_genres, dependent: :destroy
  has_many :works, through: :work_genres

  validates :name, :slug, presence: true
  validates :slug, uniqueness: true
  validates :tmdb_id, uniqueness: true, allow_nil: true

  before_validation :generate_slug, if: -> { slug.blank? && name.present? }

  scope :from_tmdb, -> { where.not(tmdb_id: nil) }
  scope :custom, -> { where(tmdb_id: nil) }

  def self.ransackable_attributes(_auth_object = nil)
    ['created_at', 'id', 'id_value', 'name', 'slug', 'tmdb_id', 'updated_at']
  end

  # Find genre by TMDB ID or create it
  # @param tmdb_id [Integer] TMDB genre ID
  # @param name [String] Genre name (used if creating)
  # @return [Genre, nil]
  def self.find_or_create_by_tmdb_id(tmdb_id, name: nil)
    return nil if tmdb_id.blank?

    find_by(tmdb_id: tmdb_id) || create(tmdb_id: tmdb_id, name: name)
  end

  private

  def generate_slug
    self.slug = name.parameterize
  end
end
