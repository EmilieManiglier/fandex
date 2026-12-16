# frozen_string_literal: true

# Counts the works matching the catalogue filters, and for each filter option the works it would match.
# Each facet ignores its own filter so that the counts of the other options stay meaningful.
class WorkFacets
  MIN_RATING_THRESHOLDS = [6, 7, 8, 9].freeze

  def initialize(query)
    @query = query
  end

  def call
    total = count(query.relation)

    {
      total: total,
      work_types: grouped_counts(:work_type, :work_type),
      genres: grouped_counts(:genres, 'genres.slug') { |works| works.joins(:genres) },
      countries: grouped_counts(:countries, :original_language),
      status: grouped_counts(:status, :status),
      min_rating: min_rating_counts,
      blocking_filter: total.zero? ? blocking_filter : nil
    }
  end

  private

  attr_reader :query

  def count(works)
    works.distinct.count(:id)
  end

  def grouped_counts(filter, column)
    works = query.relation(except: [filter])
    works = yield(works) if block_given?

    works.group(column).distinct.count(:id).except(nil)
  end

  # Counts every threshold in a single query. Interpolating is safe: the thresholds are integer constants
  def min_rating_counts
    selects = MIN_RATING_THRESHOLDS.map do |threshold|
      Arel.sql("COUNT(DISTINCT works.id) FILTER (WHERE works.global_rating >= #{Integer(threshold)})")
    end

    MIN_RATING_THRESHOLDS.zip(query.relation(except: [:min_rating]).pick(*selects)).to_h
  end

  # The active filter whose removal brings back the most works, suggested when nothing matches
  def blocking_filter
    filter, works_count = query.active_filters
                               .map { |key| [key, count(query.relation(except: [key]))] }
                               .max_by(&:last)
    return nil unless works_count&.positive?

    { filter: filter, count: works_count }
  end
end
