# frozen_string_literal: true

# Builds the catalogue works relation from the request params.
# Shared by the works list (filtered, sorted) and its facets (counts computed while ignoring one filter).
# Given a list, the same filters apply to the works of that list instead of the whole catalogue.
class WorksQuery
  # Filters the user can set from the catalogue, with the params each one reads
  FILTER_PARAMS = {
    search: [:search],
    work_type: [:work_type],
    genres: [:genres],
    countries: [:countries],
    keywords: [:keywords],
    status: [:status],
    min_rating: [:min_rating],
    release_year: [:year_from, :year_to],
    hide_listed: [:hide_listed]
  }.freeze

  MAX_KEYWORDS = 20

  SORTABLE_COLUMNS = ['title', 'work_type', 'status', 'global_rating', 'release_date', 'updated_at'].freeze
  # The database collation may compare bytes (C.UTF-8 in production): every uppercase letter would come before
  # the lowercase ones ("GOD EATER" far from "God Eater"). Titles are sorted by their normalized search title
  # instead: lowercased, without accents nor punctuation.
  SORT_COLUMNS = { 'title' => 'search_title' }.freeze
  EXPLICIT_SORT_PARAMS = [:sort_by, :user_rating, :rating, :with_top_rating].freeze
  USER_RATINGS = Arel::Table.new(:user_ratings)
  # Date the work was added to the list, only sortable within a list
  ADDED_AT_SORT = 'added_at'

  def self.default_order
    Work.arel_table[:release_date].desc.nulls_last
  end

  # Content hidden by the user preferences. An admin can ask for all the content (e.g. to manage the works)
  def self.hidden_content_for(user, params)
    return {} if user.nil?
    return {} if user.admin? && ActiveModel::Type::Boolean.new.cast(params[:all_content])

    user.hidden_content
  end

  def initialize(params, user: nil, list: nil)
    @params = params
    @user = user
    @list = list
  end

  # Works matching every filter except the ones listed in `except` (keys of FILTER_PARAMS), without ordering
  def relation(except: [])
    (FILTER_PARAMS.keys - except).reduce(base_scope) { |works, key| send(:"filter_#{key}", works) }
  end

  # Filtered works, eager loaded and sorted for the works list.
  # `preload` rather than `includes`: joined by a filter (e.g. genres), an association would be eager loaded
  # in the same query, dropping the extra selected columns and keeping only the genres matching the filter
  def results
    works = relation.preload(:genres, :work_genres, :poster_image_attachment, :banner_image_attachment,
                             :rich_text_synopsis)
    works = works.select('works.*', *extra_columns) if extra_columns.any?
    works = works.order_by_search_relevance(search_query) if sort_by_search_relevance?
    # The id breaks ties (same title, rating...): without it, the order of equal rows changes between queries,
    # so that a work could appear on two pages and never on another
    works.order(order).order(:id).distinct
  end

  def active_filters
    FILTER_PARAMS.keys.select { |key| active?(key) }
  end

  # Selected keywords, capped: each one is compared in every query of the catalogue and its facets
  def keywords
    @keywords ||= Array.wrap(params[:keywords]).map { |name| name.to_s.strip.downcase }
                       .compact_blank.uniq.first(MAX_KEYWORDS)
  end

  private

  attr_reader :params, :user, :list

  def active?(key)
    return hide_listed? if key == :hide_listed
    return search_query.present? if key == :search
    return min_rating.present? if key == :min_rating
    return keywords.any? if key == :keywords

    FILTER_PARAMS[key].any? { |param| params[param].present? }
  end

  def base_scope
    works = list ? list_works_scope : catalogue_scope
    works = join_user_scores(works) if user_rating_sort?
    works = works.with_rating if params[:rating].present?

    Work::FILTERABLE_SCOPES.reduce(works) do |scope, (param_key, scope_name)|
      params[param_key].present? ? scope.public_send(scope_name) : scope
    end
  end

  def catalogue_scope
    Work.where(parent_work_id: nil).excluding_hidden_content(self.class.hidden_content_for(user, params))
  end

  # Every work of the list is shown, even the content hidden by the preferences: the user added it on purpose
  def list_works_scope
    Work.joins(:list_works).where(list_works: { list_id: list.id })
  end

  # Columns selected along with the works, so that the distinct results can be ordered by them
  def extra_columns
    [('user_ratings.score' if user_rating_sort?), ('list_works.created_at AS added_at' if list)].compact
  end

  def filter_search(works)
    active?(:search) ? works.search(search_query) : works
  end

  def filter_work_type(works)
    active?(:work_type) ? works.by_work_type(params[:work_type]) : works
  end

  def filter_genres(works)
    active?(:genres) ? works.by_genres(params[:genres]) : works
  end

  def filter_countries(works)
    active?(:countries) ? works.by_countries(params[:countries]) : works
  end

  def filter_keywords(works)
    active?(:keywords) ? works.by_keywords(keywords) : works
  end

  def filter_status(works)
    active?(:status) ? works.by_status(params[:status]) : works
  end

  def filter_min_rating(works)
    active?(:min_rating) ? works.min_global_rating(min_rating) : works
  end

  def filter_release_year(works)
    works = works.released_from(params[:year_from]) if params[:year_from].present?
    works = works.released_until(params[:year_to]) if params[:year_to].present?
    works
  end

  def filter_hide_listed(works)
    hide_listed? ? works.not_in_lists_of(user) : works
  end

  # A value that is not a number is ignored rather than read as 0, which would hide the unrated works
  def min_rating
    Float(params[:min_rating], exception: false)
  end

  # Only meaningful for a signed in user browsing the catalogue
  def hide_listed?
    user.present? && list.nil? && ActiveModel::Type::Boolean.new.cast(params[:hide_listed])
  end

  def join_user_scores(works)
    works.joins("INNER JOIN (#{user_scores_sql}) user_ratings ON user_ratings.work_id = works.id")
  end

  # Score of the user for each work rated. A main work takes the average of the user season ratings, or else
  # its own rating (same rules as Work#user_scores). A season, which custom lists may hold, takes its own rating.
  def user_scores_sql
    ratings = WorkRating.joins(:work).where(user_id: user.id)
    main_work_id = 'COALESCE(works.parent_work_id, works.id)'

    main_work_scores = ratings.group(Arel.sql(main_work_id)).select(
      Arel.sql("#{main_work_id} AS work_id"),
      Arel.sql('COALESCE(AVG(work_ratings.score) FILTER (WHERE works.parent_work_id IS NOT NULL), ' \
               'AVG(work_ratings.score) FILTER (WHERE works.parent_work_id IS NULL)) AS score')
    )
    season_scores = ratings.where.not(works: { parent_work_id: nil })
                           .select(Arel.sql('works.id AS work_id, work_ratings.score AS score'))

    "#{main_work_scores.to_sql} UNION ALL #{season_scores.to_sql}"
  end

  def user_rating_sort?
    params[:user_rating].present? && user.present?
  end

  # Normalized once and shared by the search and relevance scopes
  def search_query
    @search_query ||= SearchQuery.new(params[:search])
  end

  # Relevance takes precedence only when the client did not ask for an explicit sort
  def sort_by_search_relevance?
    search_query.present? && EXPLICIT_SORT_PARAMS.none? { |key| params[key].present? }
  end

  def order
    if params[:sort_by].present? then sort_by_column
    elsif user_rating_sort? then USER_RATINGS[:score].public_send(direction(params[:user_rating]))
    elsif params[:rating].present? then { global_rating: direction(params[:rating]) }
    elsif params[:with_top_rating].present? then { global_rating: :desc }
    else fallback_order
    end
  end

  # The works of a list come latest added first
  def fallback_order
    list ? Arel.sql(ADDED_AT_SORT).desc : self.class.default_order
  end

  def sort_by_column
    column = params[:sort_by]
    return Arel.sql(ADDED_AT_SORT).public_send(sort_direction) if list && column == ADDED_AT_SORT
    return fallback_order unless SORTABLE_COLUMNS.include?(column)

    # Works without a value (e.g. unrated) come last whatever the direction
    Work.arel_table[SORT_COLUMNS.fetch(column, column)].public_send(sort_direction).nulls_last
  end

  def sort_direction
    params[:sort_order] == 'desc' ? :desc : :asc
  end

  def direction(value)
    value == 'asc' ? :asc : :desc
  end
end
