# frozen_string_literal: true

# Imports the movies and TV shows released recently or about to be, the most popular first: the monthly TMDB sync
# ranks every work since 1990 by popularity, which leaves most of the upcoming works out. TV shows count when an
# episode airs in the window, which brings back many long running shows already imported.
# New works only: the works already imported are skipped (one query each), the listed ones being refreshed by
# TmdbListedWorksRefresh and the other ones by the monthly sync. Updating them all made a run exceed 40 minutes.
class TmdbReleasesSyncJob < ApplicationJob
  class ImportError < StandardError; end

  queue_as :tmdb

  PAGES = 3
  PAST_DAYS = 30
  FUTURE_DAYS = 180
  # Theatrical releases only: without votes to require yet, they keep the direct-to-video softcore films out
  THEATRICAL_RELEASE_TYPES = '2|3'

  # @return [Hash] Results of the import, by kind of work
  def perform(pages: PAGES, date: Date.current)
    window = { from: (date - PAST_DAYS).iso8601, to: (date + FUTURE_DAYS).iso8601 }
    results = { movies: import_movies(pages, window), series: import_tv(pages, window),
                anime: import_anime(pages, window) }

    results.each { |kind, kind_results| log_results(kind, kind_results) }
    errors_count = results.values.sum { it[:errors].count }
    raise ImportError, "#{errors_count} import errors" if errors_count.positive?

    results
  end

  private

  def import_movies(pages, window)
    WorkImporter.call(source: :tmdb, media_type: :movies, pages: pages, update_existing: false,
                      'primary_release_date.gte': window[:from], 'primary_release_date.lte': window[:to],
                      min_movie_votes: nil, with_release_type: THEATRICAL_RELEASE_TYPES)
  end

  def import_tv(pages, window, **filters)
    WorkImporter.call(source: :tmdb, media_type: :tv, pages: pages, update_existing: false, import_seasons: true,
                      'air_date.gte': window[:from], 'air_date.lte': window[:to], **filters)
  end

  def import_anime(pages, window)
    import_tv(pages, window, work_type: 'anime', with_genres: '16',
                             with_origin_country: ExternalApis::Tmdb::Mapper::ANIME_ORIGIN_COUNTRY)
  end

  def log_results(kind, results)
    Rails.logger.info "[TmdbReleasesSyncJob] #{kind} - Imported: #{results[:imported]}, " \
                      "Updated: #{results[:updated]}, Errors: #{results[:errors].count}"
    results[:errors].each do |error|
      Rails.logger.warn "[TmdbReleasesSyncJob] #{kind} error - #{error[:title]}: #{error[:error]}"
    end
  end
end
