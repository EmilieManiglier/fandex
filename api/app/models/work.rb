# frozen_string_literal: true

# The Work model represents a movie, series, anime or manga. A work can also be a season of another work.
class Work < ApplicationRecord
  attr_accessor :remove_poster_image, :remove_banner_image, :custom_genres

  belongs_to :franchise, optional: true, counter_cache: true
  belongs_to :parent_work, class_name: 'Work', optional: true, inverse_of: :seasons

  has_many :seasons, class_name: 'Work', foreign_key: :parent_work_id, dependent: :destroy,
                     inverse_of: :parent_work
  has_many :work_genres, dependent: :destroy
  has_many :genres, through: :work_genres
  has_many :list_works, dependent: :destroy
  has_many :lists, through: :list_works
  has_many :work_ratings, dependent: :destroy
  has_many :work_progresses, dependent: :destroy
  has_many :work_watch_dates, dependent: :destroy
  has_many :work_watch_counts, dependent: :destroy
  has_many :comments, dependent: :destroy
  # Deleted in one query: they have no destroy callbacks
  has_many :notifications, dependent: :delete_all
  has_many :release_alerts, dependent: :delete_all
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
    tmdb: 'tmdb',
    anilist: 'anilist'
  }

  # Unit in which a user progression is counted, by work type. Movies have no progression.
  PROGRESS_UNITS = {
    'serie' => 'episode',
    'anime' => 'episode',
    'manga' => 'chapter',
    'manhwa' => 'chapter'
  }.freeze

  # Work types found among the TMDB TV shows, the other ones among the TMDB movies
  TMDB_TV_WORK_TYPES = ['serie', 'anime'].freeze

  FILTERABLE_SCOPES = {
    with_poster: :with_poster,
    with_release_date: :with_release_date,
    with_top_rating: :with_rating,
    with_synopsis: :with_synopsis
  }.freeze

  # The release year is not always filled in: fall back to the year of the release date
  RELEASE_YEAR_SQL = 'COALESCE(works.release_year, EXTRACT(YEAR FROM works.release_date)::integer)'

  # Language groups a user can hide, by work type. Any other (or unknown) original language falls in 'other'
  MAIN_CONTENT_LANGUAGES = ['en', 'fr', 'ko', 'ja'].freeze
  OTHER_CONTENT_LANGUAGE = 'other'
  CONTENT_LANGUAGES = [*MAIN_CONTENT_LANGUAGES, OTHER_CONTENT_LANGUAGE].freeze
  # Never NULL, so that negating a condition on it keeps the works without original language
  CONTENT_LANGUAGE_SQL = <<~SQL.squish.freeze
    CASE WHEN works.original_language IN (#{MAIN_CONTENT_LANGUAGES.map { |code| "'#{code}'" }.join(', ')})
    THEN works.original_language ELSE '#{OTHER_CONTENT_LANGUAGE}' END
  SQL

  # TMDB numbers movies and TV shows separately: a movie and a TV show can share the same id
  scope :with_tmdb_id, lambda { |tmdb_id, tmdb_type|
    where(tmdb_id: tmdb_id, work_type: tmdb_type.to_sym == :movie ? 'movie' : TMDB_TV_WORK_TYPES)
  }

  # Set when the date of the count is given along with it (admin form): it is then kept as is
  attr_accessor :unit_count_date_given

  validates :title, :slug, :work_type, presence: true
  validates :slug, uniqueness: true
  validates :anilist_id, uniqueness: true, allow_nil: true
  validate :tmdb_id_unique_for_tmdb_type, if: :tmdb_id?
  validates :season_number, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :episode_count, :chapter_count, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :unit_count_updated_on, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :season_number, presence: true, if: :parent_work_id?
  # A season follows the franchise of its main work, so that franchises only count and list main works
  validates :franchise_id, absence: true, if: :parent_work_id?
  validate :parent_work_cannot_be_self

  scope :by_work_type, ->(type) { where(work_type: type) }
  scope :tmdb_tv_shows, -> { where(work_type: TMDB_TV_WORK_TYPES, parent_work_id: nil).where.not(tmdb_id: nil) }
  scope :with_poster, lambda {
    left_joins(:poster_image_attachment)
      .where.not(active_storage_attachments: { id: nil })
      .or(where.not(poster: [nil, '']))
  }
  scope :with_serialized_associations, lambda {
    includes(:genres, :rich_text_synopsis, poster_image_attachment: :blob, banner_image_attachment: :blob)
  }
  scope :with_release_date, -> { where.not(release_date: nil) }
  scope :with_rating, -> { where.not(global_rating: nil) }
  scope :with_synopsis, -> { joins(:rich_text_synopsis).where.not(action_text_rich_texts: { body: [nil, ''] }) }
  scope :by_status, ->(status) { where(status: status) }
  scope :by_genres, ->(slugs) { joins(:genres).where(genres: { slug: slugs }) }
  scope :by_countries, ->(codes) { where(original_language: codes) }
  # Works having any of the keywords, whatever their case: TMDB keywords are lowercase, AniList tags capitalized
  scope :by_keywords, lambda { |names|
    where("EXISTS (SELECT 1 FROM unnest(works.keywords) AS keyword WHERE #{keywords_condition('keyword', names)})")
  }
  scope :min_global_rating, ->(rating) { where(global_rating: rating.to_f..) }
  scope :released_from, ->(year) { where("#{RELEASE_YEAR_SQL} >= ?", year.to_i) }
  scope :released_until, ->(year) { where("#{RELEASE_YEAR_SQL} <= ?", year.to_i) }
  # Excludes the language groups hidden by work type, e.g. { 'movie' => ['ko'] } hides the korean movies
  scope :excluding_hidden_content, lambda { |hidden_content|
    hidden_content.reduce(all) do |works, (work_type, languages)|
      works.where.not("works.work_type = ? AND #{CONTENT_LANGUAGE_SQL} IN (?)", work_type, languages)
    end
  }
  # Works an actor played in, by TMDB person id (uses the jsonb_path_ops GIN index of cast_members)
  scope :with_cast_member, ->(person_id) { where('works.cast_members @> ?', [{ id: person_id }].to_json) }
  scope :not_in_lists_of, lambda { |user|
    where.not(id: ListWork.joins(:list).where(lists: { user_id: user.id }).select(:work_id))
  }
  # Matches the term (String or SearchQuery), case, accent and punctuation insensitive:
  # - 3+ characters: the whole term in the title, alternative titles, slug or synopsis, or all its words in any
  #   order in the title, alternative titles or slug ("looney cartoons" finds "Looney Tunes Cartoons"),
  #   or the name of a cast or crew member ("keanu reeves", see `search_people`).
  #   Each word of 3+ characters is also looked for in `search_document`, indexed with pg_trgm (GIN)
  #   for LIKE '%word%';
  # - 1-2 characters: titles starting with the term only (trigrams need 3 characters),
  #   through the `search_title` text_pattern_ops index.
  scope :search, lambda { |term|
    query = SearchQuery.wrap(term)
    next all if query.blank?
    next where('works.search_title LIKE ?', query.prefix_pattern) if query.short?

    words_conditions = ['works.search_title', 'works.search_alternative_titles', 'works.search_slug']
                       .map { |column| "(#{query.all_words_condition(column)})" }
    # Words shorter than a trigram cannot narrow the index scan: only the per field conditions check them.
    # A cast or crew member is matched by their whole name only: words of two people must not add up.
    people_condition = 'works.search_people LIKE :contains'
    indexed_words = query.indexed_words
    works = if indexed_words.empty?
              all
            else
              where("(#{query.all_words_condition('works.search_document', only: indexed_words)}) " \
                    "OR #{people_condition}", contains: query.contains_pattern)
            end

    works.where("works.search_document LIKE :contains OR #{words_conditions.join(' OR ')} OR #{people_condition}",
                contains: query.contains_pattern)
  }

  # Orders works by search relevance: exact title > title prefix > title contains > title with all the words >
  # alternative title/slug > synopsis.
  # The rank expression is also selected (as `search_rank`) so it stays compatible with DISTINCT queries.
  # Ordering by the expression, not its alias, keeps it valid in the DISTINCT subquery Rails builds
  # when eager loading with a limit (e.g. search combined with the genres filter).
  scope :order_by_search_relevance, lambda { |term|
    query = SearchQuery.wrap(term)
    patterns = { exact: query.normalized, prefix: query.prefix_pattern, contains: query.contains_pattern }
    rank_sql = sanitize_sql_array([<<~SQL.squish, patterns])
      CASE
        WHEN works.search_title = :exact THEN 0
        WHEN works.search_title LIKE :prefix THEN 1
        WHEN works.search_title LIKE :contains THEN 2
        WHEN #{query.all_words_condition('works.search_title')} THEN 3
        WHEN works.search_alternative_titles LIKE :contains OR works.search_slug LIKE :contains THEN 4
        ELSE 5
      END
    SQL

    relation = select_values.empty? ? select(arel_table[Arel.star]) : all
    relation.select(Arel.sql("#{rank_sql} AS search_rank")).order(Arel.sql("#{rank_sql} ASC"))
  }

  before_validation :regenerate_slug_from_latin_title, if: -> { persisted? && title_changed? && !slug_changed? }
  before_validation :generate_slug, if: -> { slug.blank? }
  before_validation :ensure_unique_slug, if: -> { slug.present? && (new_record? || slug_changed?) }

  before_save :refresh_search_columns, if: :search_columns_outdated?
  before_save :refresh_search_people, if: -> { cast_members_changed? || crew_members_changed? }
  before_save :refresh_unit_count_updated_on, if: -> { episode_count_changed? || chapter_count_changed? }
  # Set when several seasons are created together, so that the actions move once they all exist
  attr_accessor :skip_main_work_actions_transfer

  after_create :take_over_main_work_actions, if: :first_regular_season?, unless: :skip_main_work_actions_transfer
  after_save :recalculate_global_rating!, if: -> { saved_change_to_tmdb_rating? || saved_change_to_anilist_rating? }
  # A work in the catalog is not excluded from the imports: added again on purpose, the syncs update it again
  after_save :remove_from_exclusion_list, if: lambda {
    saved_change_to_tmdb_id? || saved_change_to_anilist_id? || saved_change_to_work_type?
  }

  def season_group
    parent_work || self
  end

  # A season has no franchise of its own: it belongs to the franchise of its main work
  def resolved_franchise
    franchise || parent_work&.franchise
  end

  # Not released yet: a release alert can be asked for it (see ReleaseAlert). A known release date prevails over
  # the status, which may be out of date (e.g. a work created by hand still "upcoming" once released)
  def upcoming_release?
    release_date ? release_date.after?(Date.current) : upcoming?
  end

  def progress_unit
    PROGRESS_UNITS[work_type]
  end

  def trackable_progress?
    progress_unit.present?
  end

  # Main work of a TV show whose seasons can be imported from TMDB, like the `tmdb_tv_shows` scope
  def tmdb_tv_show?
    TMDB_TV_WORK_TYPES.include?(work_type) && parent_work_id.nil? && tmdb_id.present?
  end

  # Released by today. TMDB announces the number of episodes of a season before it airs, so a known number
  # of episodes does not mean the season can be watched yet. A work without release date is considered aired.
  def aired?
    release_date.nil? || release_date <= Date.current
  end

  # A main work with seasons is tracked and rated season by season: its own number of episodes is often unknown
  def tracked_by_seasons?
    parent_work_id.nil? && seasons.exists?
  end

  # Number of episodes or chapters, nil when unknown or when the work has no progression
  def progress_total
    case progress_unit
    when 'episode' then episode_count
    when 'chapter' then chapter_count
    end
  end

  # Lowercased by PostgreSQL on both sides, so that every caller compares the keywords the same way
  def self.keywords_condition(column, names)
    sanitize_sql(["lower(#{column}) IN (SELECT lower(name) FROM unnest(ARRAY[?]::text[]) AS name)", names])
  end

  def self.ransackable_attributes(_auth_object = nil)
    ['alternative_titles', 'anilist_id', 'banner', 'created_at', 'franchise_id', 'global_rating', 'id', 'id_value',
     'original_language', 'poster', 'release_date', 'slug', 'source', 'status', 'title', 'tmdb_id',
     'updated_at', 'work_type']
  end

  def self.ransackable_associations(_auth_object = nil)
    ['franchise']
  end

  # A season that is the only one of its main work stands for it: they are rated, tracked and listed as one.
  # Queried rather than read from the association, which may have been loaded before this season was created.
  def only_season?
    parent_work_id? && Work.where(parent_work_id: parent_work_id).count == 1
  end

  # The work to add to the list in place of this one: default lists (favorites, "À voir", "Vu") hold main works
  # only, and the only season of a main work is listed as its main work
  def listed_in(list)
    parent_work_id? && (list.is_auto_list? || only_season?) ? parent_work : self
  end

  # Score given by each user, as { user_id => score }. A main work with seasons takes the average of the user
  # season ratings, or else the rating the user gave to the main work before it was rated season by season.
  def user_scores
    own_scores = work_ratings.pluck(:user_id, :score).to_h
    return own_scores unless tracked_by_seasons?

    own_scores.merge(season_average_scores(WorkRating.all))
  end

  # Score of the user, with the same rules as user_scores
  def user_score(user)
    return nil unless user
    return user.work_ratings.find_by(work: self)&.score unless tracked_by_seasons?

    season_average_scores(user.work_ratings)[user.id] || user.work_ratings.find_by(work: self)&.score
  end

  def recalculate_global_rating!
    scores = user_scores.values.concat([tmdb_rating, anilist_rating].compact)

    update!(global_rating: scores.present? ? (scores.sum / scores.size).round(1) : nil)
  end

  # Returns the poster URL: uploaded image takes priority over the external (TMDB, AniList) URL
  def poster_url
    return Rails.application.routes.url_helpers.rails_blob_url(poster_image) if poster_image.attached?

    poster
  end

  # Returns the banner URL: uploaded image takes priority over the external (TMDB, AniList) URL
  def banner_url
    return Rails.application.routes.url_helpers.rails_blob_url(banner_image) if banner_image.attached?

    banner
  end

  # Cast or crew member whose name holds the searched term, nil when the work matched on something else
  # @param term [String, SearchQuery]
  # @return [Hash, nil] { name:, role: 'cast' | 'crew' }
  def person_matching(term)
    query = SearchQuery.wrap(term)
    return nil if query.short?

    [['cast', cast_members], ['crew', crew_members]].each do |role, people|
      # Same names as the search column: romanized, original and reversed
      person = people.find do |member|
        WorkSearchPeople.document(cast_members: [member], crew_members: []).to_s.include?(query.normalized)
      end
      return { name: person['name'], role: role } if person
    end
    nil
  end

  # Adds titles to the alternative ones, skipping those already known (the title included), case and accents ignored
  # @param titles [Array<String>]
  def add_alternative_titles(titles)
    self.alternative_titles = [title.to_s, *alternative_titles, *titles].uniq { SearchNormalizer.normalize(it.to_s) }
                                                                        .drop(1).compact_blank
  end

  # Kind of the work on TMDB, whose movies and TV shows are numbered separately
  def tmdb_type
    movie? ? :movie : :tv
  end

  private

  def tmdb_id_unique_for_tmdb_type
    return unless Work.with_tmdb_id(tmdb_id, tmdb_type).where.not(id: id).exists?

    errors.add(:tmdb_id, :taken)
  end

  # Specials (season 0) are not a first season: TMDB lists them before season 1
  def first_regular_season?
    parent_work_id? && season_number.to_i.positive? &&
      Work.where(parent_work_id: parent_work_id, season_number: 1..).count == 1
  end

  # A main work that gets its first season is from then on rated and tracked through it
  def take_over_main_work_actions
    MainWorkActionsTransfer.call(parent_work)
  end

  def season_average_scores(ratings)
    ratings.where(work_id: seasons.select(:id))
           .group(:user_id)
           .average(:score)
           .transform_values { |score| score.to_f.round(1) }
  end

  # The synopsis association is only checked when already loaded: assigning `synopsis=` always loads it,
  # so an unloaded association means an unchanged synopsis (avoids one query per save).
  def search_columns_outdated?
    WorkSearchColumns::COLUMNS.any? { |column| self[column].nil? } ||
      title_changed? || slug_changed? || alternative_titles_changed? ||
      (association(:rich_text_synopsis).loaded? && rich_text_synopsis&.changed?)
  end

  # The date of a count goes with it: cleared along with the count, and moved to today when a dated count changes
  # without a date given (e.g. by an import). The date an admin gives with the count is kept, even unchanged.
  def refresh_unit_count_updated_on
    if progress_total.nil?
      self.unit_count_updated_on = nil
    elsif unit_count_updated_on.present? && !unit_count_updated_on_changed? && !unit_count_date_given
      self.unit_count_updated_on = Date.current
    end
  end

  def refresh_search_people
    self.search_people = WorkSearchPeople.document(cast_members: cast_members, crew_members: crew_members)
  end

  def refresh_search_columns
    assign_attributes(
      WorkSearchColumns.compute(
        title: title, slug: slug, alternative_titles: alternative_titles,
        synopsis: rich_text_synopsis&.body&.to_plain_text
      )
    )
  end

  # The slug of a title in another script (japanese, korean...) loses its words, e.g. "work-1691865" or
  # "saison-1-10": it is generated again once the work gets a title fully in latin script
  def remove_from_exclusion_list
    ExcludedWork.of_work(self).delete_all
  end

  def regenerate_slug_from_latin_title
    non_latin_letter = /[^\p{Latin}\P{L}]/
    return unless title_was.to_s.match?(non_latin_letter) && title.present? && !title.match?(non_latin_letter)

    self.slug = nil
  end

  def generate_slug
    base_slug = title.to_s.parameterize
    # Fallback for non-latin characters (Chinese, Japanese, etc.)
    base_slug = "work-#{tmdb_id || anilist_id || SecureRandom.hex(4)}" if base_slug.blank?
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
