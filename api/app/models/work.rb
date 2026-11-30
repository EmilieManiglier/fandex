# frozen_string_literal: true

# The Work model represents a movie, series, anime or manga. A work can also be a season of another work.
class Work < ApplicationRecord
  attr_accessor :remove_poster_image, :remove_banner_image, :custom_genres

  belongs_to :franchise, optional: true
  belongs_to :parent_work, class_name: 'Work', optional: true, inverse_of: :seasons

  has_many :seasons, class_name: 'Work', foreign_key: :parent_work_id, dependent: :destroy,
                     inverse_of: :parent_work
  has_many :work_genres, dependent: :destroy
  has_many :genres, through: :work_genres
  has_many :list_works, dependent: :destroy
  has_many :lists, through: :list_works
  has_many :work_ratings, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :duplicate_reports, class_name: 'WorkDuplicate', dependent: :destroy
  has_many :reported_as_duplicate, class_name: 'WorkDuplicate', foreign_key: :duplicate_work_id,
                                   dependent: :destroy, inverse_of: :duplicate_work

  has_one_attached :poster_image
  has_one_attached :banner_image

  has_rich_text :synopsis

  enum :work_type, {
    movie: 'movie',
    serie: 'serie',
    anime: 'anime',
    manga: 'manga',
    manhwa: 'manhwa'
  }

  enum :status, {
    ongoing: 'ongoing',
    finished: 'finished',
    cancelled: 'cancelled',
    upcoming: 'upcoming'
  }

  enum :source, {
    manual: 'manual',
    tmdb: 'tmdb'
  }

  FILTERABLE_SCOPES = {
    with_poster: :with_poster,
    with_release_date: :with_release_date,
    with_top_rating: :with_rating,
    with_synopsis: :with_synopsis
  }.freeze

  FILTERABLE_ATTRIBUTES = {
    genres: :by_genres,
    countries: :by_countries,
    status: :by_status
  }.freeze

  validates :title, :slug, :work_type, presence: true
  validates :slug, uniqueness: true
  validates :tmdb_id, uniqueness: true, allow_nil: true
  validates :season_number, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :episode_count, :chapter_count, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :season_number, presence: true, if: :parent_work_id?
  validate :parent_work_cannot_be_self

  scope :by_work_type, ->(type) { where(work_type: type) }
  scope :with_poster, lambda {
    left_joins(:poster_image_attachment)
      .where.not(active_storage_attachments: { id: nil })
      .or(where.not(poster: [nil, '']))
  }
  scope :with_release_date, -> { where.not(release_date: nil) }
  scope :with_rating, -> { where.not(global_rating: nil) }
  scope :with_synopsis, -> { joins(:rich_text_synopsis).where.not(action_text_rich_texts: { body: [nil, ''] }) }
  scope :by_status, ->(status) { where(status: status) }
  scope :by_genres, ->(slugs) { joins(:genres).where(genres: { slug: slugs }) }
  scope :by_countries, ->(codes) { where(original_language: codes) }
  # Matches the term in the title, slug, alternative titles or synopsis (HTML tags stripped).
  # Case and accent insensitive
  scope :search, lambda { |term|
    where(<<~SQL.squish, term: "%#{sanitize_sql_like(term.to_s.strip)}%")
      unaccent(works.title) ILIKE unaccent(:term)
      OR works.slug ILIKE unaccent(:term)
      OR unaccent(array_to_string(works.alternative_titles, ' ')) ILIKE unaccent(:term)
      OR EXISTS (
        SELECT 1 FROM action_text_rich_texts search_synopsis
        WHERE search_synopsis.record_type = 'Work'
          AND search_synopsis.record_id = works.id
          AND search_synopsis.name = 'synopsis'
          AND unaccent(regexp_replace(search_synopsis.body, '<[^>]+>', ' ', 'g')) ILIKE unaccent(:term)
      )
    SQL
  }

  # Orders works by search relevance: exact title > title prefix > title contains > alternative title/slug > synopsis.
  # The rank is exposed as a `search_rank` column so it stays compatible with DISTINCT queries.
  scope :order_by_search_relevance, lambda { |term|
    rank_sql = sanitize_sql_array([<<~SQL.squish, search_rank_params(term)])
      CASE
        WHEN unaccent(works.title) ILIKE unaccent(:exact) THEN 0
        WHEN unaccent(works.title) ILIKE unaccent(:prefix) THEN 1
        WHEN unaccent(works.title) ILIKE unaccent(:contains) THEN 2
        WHEN unaccent(array_to_string(works.alternative_titles, ' ')) ILIKE unaccent(:contains)
          OR works.slug ILIKE unaccent(:contains) THEN 3
        ELSE 4
      END AS search_rank
    SQL

    relation = select_values.empty? ? select(arel_table[Arel.star]) : all
    relation.select(Arel.sql(rank_sql)).order(Arel.sql('search_rank ASC'))
  }

  before_validation :generate_slug, if: -> { slug.blank? }
  before_validation :ensure_unique_slug, if: -> { slug.present? && (new_record? || slug_changed?) }

  after_save :recalculate_global_rating!, if: :saved_change_to_tmdb_rating?

  def self.search_rank_params(term)
    sanitized = sanitize_sql_like(term.to_s.strip)
    { exact: sanitized, prefix: "#{sanitized}%", contains: "%#{sanitized}%" }
  end

  def season_group
    parent_work || self
  end

  def self.ransackable_attributes(_auth_object = nil)
    ['alternative_titles', 'banner', 'created_at', 'franchise_id', 'global_rating', 'id', 'id_value',
     'original_language', 'poster', 'release_date', 'slug', 'source', 'status', 'title', 'tmdb_id',
     'updated_at', 'work_type']
  end

  def self.ransackable_associations(auth_object = nil)
    ['franchise']
  end

  def recalculate_global_rating!
    scores = work_ratings.pluck(:score)
    scores << tmdb_rating if tmdb_rating.present?

    update!(global_rating: scores.present? ? (scores.sum / scores.size).round(1) : nil)
  end

  # Returns the poster URL: uploaded image takes priority over TMDB URL
  def poster_url
    return Rails.application.routes.url_helpers.rails_blob_url(poster_image) if poster_image.attached?

    poster
  end

  # Returns the banner URL: uploaded image takes priority over TMDB URL
  def banner_url
    return Rails.application.routes.url_helpers.rails_blob_url(banner_image) if banner_image.attached?

    banner
  end

  private

  def generate_slug
    base_slug = title.parameterize
    # Fallback for non-latin characters (Chinese, Japanese, etc.)
    base_slug = "work-#{tmdb_id || SecureRandom.hex(4)}" if base_slug.blank?
    self.slug = base_slug
  end

  def ensure_unique_slug
    return unless Work.exists?(slug: slug)

    # Add suffix to make slug unique
    base_slug = slug
    counter = 1
    while Work.exists?(slug: slug)
      self.slug = "#{base_slug}-#{counter}"
      counter += 1
    end
  end

  def parent_work_cannot_be_self
    errors.add(:parent_work, 'cannot be the same work') if parent_work_id.present? && parent_work_id == id
  end
end
