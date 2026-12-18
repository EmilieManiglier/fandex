# frozen_string_literal: true

# Builds the catalogue works relation from the request params.
# Shared by the works list (filtered, sorted) and its facets (counts computed while ignoring one filter).
class WorksQuery
  # Filters the user can set from the catalogue, with the params each one reads
  FILTER_PARAMS = {
    search: [:search],
    work_type: [:work_type],
    genres: [:genres],
    countries: [:countries],
    status: [:status],
    min_rating: [:min_rating],
    release_year: [:year_from, :year_to],
    hide_listed: [:hide_listed]
  }.freeze

  SORTABLE_COLUMNS = ['title', 'work_type', 'status', 'global_rating', 'release_date'].freeze
  EXPLICIT_SORT_PARAMS = [:sort_by, :user_rating, :rating, :with_top_rating].freeze

  def self.default_order
    Work.arel_table[:release_date].desc.nulls_last
  end

  # Content hidden by the user preferences. An admin can ask for all the content (e.g. to manage the works)
  def self.hidden_content_for(user, params)
    return {} if user.nil?
    return {} if user.admin? && ActiveModel::Type::Boolean.new.cast(params[:all_content])

    user.hidden_content
  end

  def initialize(params, user: nil)
    @params = params
    @user = user
  end

  # Works matching every filter except the ones listed in `except` (keys of FILTER_PARAMS), without ordering
  def relation(except: [])
    (FILTER_PARAMS.keys - except).reduce(base_scope) { |works, key| send(:"filter_#{key}", works) }
  end

  # Filtered works, eager loaded and sorted for the works list
  def results
    works = relation.includes(:genres, :work_genres, :poster_image_attachment, :banner_image_attachment,
                              :rich_text_synopsis)
    works = works.select('works.*, work_ratings.score') if user_rating_sort?
    works = works.order_by_search_relevance(search_query) if sort_by_search_relevance?
    works.order(order).distinct
  end

  def active_filters
    FILTER_PARAMS.keys.select { |key| active?(key) }
  end

  private

  attr_reader :params, :user

  def active?(key)
    return hide_listed? if key == :hide_listed
    return search_query.present? if key == :search
    return min_rating.present? if key == :min_rating

    FILTER_PARAMS[key].any? { |param| params[param].present? }
  end

  def base_scope
    works = Work.where(parent_work_id: nil).excluding_hidden_content(self.class.hidden_content_for(user, params))
    works = works.joins(:work_ratings).where(work_ratings: { user_id: user.id }) if user_rating_sort?
    works = works.with_rating if params[:rating].present?

    Work::FILTERABLE_SCOPES.reduce(works) do |scope, (param_key, scope_name)|
      params[param_key].present? ? scope.public_send(scope_name) : scope
    end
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

  # Only meaningful for a signed in user
  def hide_listed?
    user.present? && ActiveModel::Type::Boolean.new.cast(params[:hide_listed])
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
    elsif user_rating_sort? then { work_ratings: { score: direction(params[:user_rating]) } }
    elsif params[:rating].present? then { global_rating: direction(params[:rating]) }
    elsif params[:with_top_rating].present? then { global_rating: :desc }
    else self.class.default_order
    end
  end

  def sort_by_column
    column = params[:sort_by]
    return self.class.default_order unless SORTABLE_COLUMNS.include?(column)

    # Works without a value (e.g. unrated) come last whatever the direction
    Work.arel_table[column].public_send(params[:sort_order] == 'desc' ? :desc : :asc).nulls_last
  end

  def direction(value)
    value == 'asc' ? :asc : :desc
  end
end
