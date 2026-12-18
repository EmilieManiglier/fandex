# frozen_string_literal: true

# The Franchise model represents a franchise (e.g. Marvel, Star Wars).
# It has many works and is identified by a unique slug.
# Franchises can be imported from TMDB collections, a franchise can gather several of them.
class Franchise < ApplicationRecord
  INHERITABLE_ATTRIBUTES = ['description', 'poster', 'banner'].freeze

  has_many :works, dependent: :nullify
  has_many :external_ids, class_name: 'FranchiseExternalId', dependent: :destroy, inverse_of: :franchise

  validates :name, :slug, presence: true
  validates :slug, uniqueness: true

  before_validation :generate_slug, if: -> { slug.blank? }
  before_validation :ensure_unique_slug, if: -> { slug.present? && (new_record? || slug_changed?) }

  scope :from_tmdb, -> { where(id: FranchiseExternalId.tmdb.select(:franchise_id)) }

  # Find or create a franchise from TMDB collection data
  # @param collection_data [Hash] TMDB collection { id, name, poster_path, backdrop_path }
  # @return [Franchise, nil]
  def self.find_or_create_from_tmdb(collection_data)
    return nil if collection_data.blank?

    tmdb_collection_franchise(collection_data['id']) ||
      # Savepoint: when called inside a transaction, a unique violation must not abort the whole transaction
      transaction(requires_new: true) do
        create!(
          name: collection_data['name'],
          poster: ExternalApis::Tmdb::Client.image_url(collection_data['poster_path']),
          banner: ExternalApis::Tmdb::Client.image_url(collection_data['backdrop_path'], size: 'original'),
          external_ids: [FranchiseExternalId.new(source: :tmdb, external_id: collection_data['id'])]
        )
      end
  rescue ActiveRecord::RecordNotUnique
    # The franchise was created meanwhile by a concurrent import
    tmdb_collection_franchise(collection_data['id'])
  end

  # @param collection_id [Integer] TMDB collection id
  # @return [Franchise, nil]
  def self.tmdb_collection_franchise(collection_id)
    FranchiseExternalId.tmdb.find_by(external_id: collection_id)&.franchise
  end

  # Links main works (seasons excluded) to the franchise, whatever their previous franchise
  # @param work_ids [Array<Integer>]
  def attach_works!(work_ids)
    transaction do
      Work.where(id: work_ids, parent_work_id: nil).find_each do |work|
        work.update!(franchise: self)
      end
    end
  end

  # Moves the works and external ids of another franchise into this one, then destroys the other franchise.
  # Blank description, poster and banner are filled with the ones of the other franchise.
  # @param other [Franchise]
  def absorb!(other)
    raise ArgumentError, 'A franchise cannot absorb itself' if other.id == id

    # Plain foreign key moves: the works count is reset below and nothing else depends on them
    transaction do
      other.external_ids.update_all(franchise_id: id) # rubocop:disable Rails/SkipsModelValidations
      other.works.update_all(franchise_id: id) # rubocop:disable Rails/SkipsModelValidations
      update!(INHERITABLE_ATTRIBUTES.select { |attribute| self[attribute].blank? }.index_with { |attr| other[attr] })
      other.reload.destroy!
      Franchise.reset_counters(id, :works)
    end
  end

  private

  # Names without latin characters (Korean, Japanese...) cannot be parameterized
  def generate_slug
    fallback_id = external_ids.first&.external_id || SecureRandom.hex(4)
    self.slug = name.to_s.parameterize.presence || "franchise-#{fallback_id}"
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
