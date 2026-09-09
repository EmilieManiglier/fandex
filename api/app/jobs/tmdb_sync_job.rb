# frozen_string_literal: true

# Job to sync works from TMDB on a scheduled basis
class TmdbSyncJob < ApplicationJob
  queue_as :tmdb

  PAGES_PER_SYNC = 5
  BACKFILL_BATCH_SIZE = 10
  MINIMUM_RELEASE_DATE = '1980-01-01'

  def perform(media_type: :all, full_sync: false, page_start: 1, batch_size: BACKFILL_BATCH_SIZE)
    Rails.logger.info "[TmdbSyncJob] Starting sync for #{media_type}"

    if full_sync
      enqueue_backfill(media_type, page_start: page_start, batch_size: batch_size)
      return
    end

    case media_type.to_sym
    when :movies
      sync_movies
    when :tv
      sync_tv_shows
    when :all
      sync_movies
      sync_tv_shows
    else
      Rails.logger.error "[TmdbSyncJob] Unknown media type: #{media_type}"
    end

    Rails.logger.info '[TmdbSyncJob] Sync completed'
  end

  private

  def enqueue_backfill(media_type, page_start:, batch_size:)
    if media_type.to_sym == :all && page_start.to_i == 1
      [:movies, :tv, :anime].each do |type|
        self.class.perform_later(media_type: type, full_sync: true, page_start: 1, batch_size: batch_size)
      end
      return
    end

    results = case media_type.to_sym
              when :movies
                sync_movies(full_sync: true, page_start: page_start, batch_size: batch_size)
              when :tv
                sync_tv_shows(full_sync: true, page_start: page_start, batch_size: batch_size, include_anime: false)
              when :anime
                sync_anime(full_sync: true, page_start: page_start, batch_size: batch_size)
              end

    return unless results[:next_page]

    self.class.perform_later(media_type: media_type, full_sync: true,
                             page_start: results[:next_page], batch_size: batch_size)
  end

  def sync_movies(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC)
    results = WorkImporter.call(
      source: :tmdb,
      media_type: :movies,
      pages: full_sync ? batch_size : PAGES_PER_SYNC,
      page_start: page_start,
      update_existing: true,
      'primary_release_date.gte': MINIMUM_RELEASE_DATE,
      sort_by: full_sync ? 'release_date.asc' : 'release_date.desc'
    )

    log_results('Movies', results)
    results
  end

  def sync_tv_shows(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC, include_anime: true)
    tv_results = WorkImporter.call(
      source: :tmdb,
      media_type: :tv,
      pages: full_sync ? batch_size : PAGES_PER_SYNC,
      page_start: page_start,
      import_seasons: true,
      update_existing: true,
      'first_air_date.gte': MINIMUM_RELEASE_DATE,
      sort_by: full_sync ? 'first_air_date.asc' : 'first_air_date.desc'
    )
    log_results('TV Shows', tv_results)

    return tv_results unless include_anime

    anime_results = sync_anime
    tv_results[:next_page] = anime_results[:next_page] if tv_results[:next_page].nil?
    tv_results
  end

  def sync_anime(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC)
    results = WorkImporter.call(
      source: :tmdb,
      media_type: :tv,
      pages: full_sync ? batch_size : PAGES_PER_SYNC,
      page_start: page_start,
      work_type: 'anime',
      with_genres: '16',
      import_seasons: true,
      update_existing: true,
      'first_air_date.gte': MINIMUM_RELEASE_DATE,
      sort_by: full_sync ? 'first_air_date.asc' : 'first_air_date.desc'
    )
    log_results('Anime', results)
    results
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
