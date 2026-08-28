# frozen_string_literal: true

# Job to sync works from TMDB on a scheduled basis
# This job fetches new movies and TV shows from TMDB and updates existing ones
class TmdbSyncJob < ApplicationJob
  queue_as :default

  # Number of pages to fetch per sync (20 results per page)
  # Adjust based on TMDB rate limits
  PAGES_PER_SYNC = 5

  def perform(media_type: :all, full_sync: false)
    Rails.logger.info "[TmdbSyncJob] Starting sync for #{media_type}"

    case media_type.to_sym
    when :movies
      sync_movies(full_sync: full_sync)
    when :tv
      sync_tv_shows(full_sync: full_sync)
    when :all
      sync_movies(full_sync: full_sync)
      sync_tv_shows(full_sync: full_sync)
    else
      Rails.logger.error "[TmdbSyncJob] Unknown media type: #{media_type}"
    end

    Rails.logger.info '[TmdbSyncJob] Sync completed'
  end

  private

  def sync_movies(full_sync:)
    results = WorkImporter.call(
      source: :tmdb,
      media_type: :movies,
      pages: full_sync ? 50 : PAGES_PER_SYNC,
      update_existing: true,
      # Sort by release date to get newest first for incremental syncs
      sort_by: 'release_date.desc'
    )

    log_results('Movies', results)
  end

  def sync_tv_shows(full_sync:)
    # Sync regular TV shows
    tv_results = WorkImporter.call(
      source: :tmdb,
      media_type: :tv,
      pages: full_sync ? 50 : PAGES_PER_SYNC,
      import_seasons: true,
      update_existing: true,
      sort_by: 'first_air_date.desc'
    )

    log_results('TV Shows', tv_results)

    # Sync anime separately (Animation genre + Japanese origin)
    anime_results = WorkImporter.call(
      source: :tmdb,
      media_type: :tv,
      pages: full_sync ? 20 : PAGES_PER_SYNC,
      work_type: 'anime',
      with_genres: '16',
      import_seasons: true,
      update_existing: true,
      sort_by: 'first_air_date.desc'
    )

    log_results('Anime', anime_results)
  end

  def log_results(category, results)
    Rails.logger.info "[TmdbSyncJob] #{category} - Imported: #{results[:imported]}, " \
                      "Updated: #{results[:updated]}, Skipped: #{results[:skipped]}, " \
                      "Errors: #{results[:errors].count}"

    return if results[:errors].empty?

    results[:errors].each do |error|
      Rails.logger.warn "[TmdbSyncJob] #{category} error - #{error[:title]}: #{error[:error]}"
    end
  end
end
