# frozen_string_literal: true

# The Franchise model represents a franchise (e.g. Marvel, Star Wars).
# It has many works and is identified by a unique slug.
# Franchises can be imported from TMDB collections.
class Franchise < ApplicationRecord
  has_many :works, dependent: :nullify

  validates :name, :slug, presence: true
  validates :slug, uniqueness: true
  validates :tmdb_id, uniqueness: true, allow_nil: true

  before_validation :generate_slug, if: -> { slug.blank? }
  before_validation :ensure_unique_slug, if: -> { slug.present? && (new_record? || slug_changed?) }

  scope :from_tmdb, -> { where.not(tmdb_id: nil) }

  # Find or create a franchise from TMDB collection data
  # @param collection_data [Hash] TMDB collection { id, name, poster_path, backdrop_path }
  # @return [Franchise, nil]
  def self.find_or_create_from_tmdb(collection_data)
    return nil if collection_data.blank?

    tmdb_id = collection_data['id']
    existing = find_by(tmdb_id: tmdb_id)
    return existing if existing

    create(
      name: collection_data['name'],
      tmdb_id: tmdb_id,
      poster: ExternalApis::Tmdb::Client.image_url(collection_data['poster_path']),
      banner: ExternalApis::Tmdb::Client.image_url(collection_data['backdrop_path'], size: 'original')
    )
  end

  private

  def generate_slug
    self.slug = name.parameterize
  end

  def ensure_unique_slug
    return unless Franchise.exists?(slug: slug)

    base_slug = slug
    counter = 1
    while Franchise.exists?(slug: slug)
      self.slug = "#{base_slug}-#{counter}"
      counter += 1
    end
  end
end
