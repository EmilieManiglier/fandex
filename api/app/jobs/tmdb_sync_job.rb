# frozen_string_literal: true

# Job to sync works from TMDB on a scheduled basis
class TmdbSyncJob < ApplicationJob
  queue_as :tmdb

  PAGES_PER_SYNC = 5
  BACKFILL_BATCH_SIZE = 10
  MINIMUM_RELEASE_DATE = '1990-01-01'

  def perform(media_type: :all, full_sync: false, page_start: 1, batch_size: BACKFILL_BATCH_SIZE,
              pages: nil, max_pages: nil, minimum_release_date: MINIMUM_RELEASE_DATE)
    Rails.logger.info "[TmdbSyncJob] Starting sync for #{media_type}"

    if full_sync
      enqueue_backfill(media_type, page_start: page_start, batch_size: batch_size, max_pages: max_pages,
                       minimum_release_date: minimum_release_date)
      return
    end

    case media_type.to_sym
    when :movies
      sync_movies(pages: pages || PAGES_PER_SYNC, minimum_release_date: minimum_release_date)
    when :series, :serie
      sync_tv_shows(pages: pages || PAGES_PER_SYNC, include_anime: false,
                    minimum_release_date: minimum_release_date)
    when :anime
      sync_anime(pages: pages || PAGES_PER_SYNC, minimum_release_date: minimum_release_date)
    when :tv
      sync_tv_shows(pages: pages || PAGES_PER_SYNC, minimum_release_date: minimum_release_date)
    when :all
      sync_movies(pages: pages || PAGES_PER_SYNC, minimum_release_date: minimum_release_date)
      sync_tv_shows(pages: pages || PAGES_PER_SYNC, minimum_release_date: minimum_release_date)
    else
      Rails.logger.error "[TmdbSyncJob] Unknown media type: #{media_type}"
    end

    Rails.logger.info '[TmdbSyncJob] Sync completed'
  end

  private

  def enqueue_backfill(media_type, page_start:, batch_size:, max_pages:, minimum_release_date:)
    return if max_pages && page_start.to_i > max_pages.to_i

    batch_size = [batch_size.to_i, max_pages.to_i - page_start.to_i + 1].min if max_pages

    if media_type.to_sym == :all && page_start.to_i == 1
      [:movies, :tv, :anime].each do |type|
        self.class.perform_later(media_type: type, full_sync: true, page_start: 1, batch_size: batch_size,
                                 max_pages: max_pages, minimum_release_date: minimum_release_date)
      end
      return
    end

    results = case media_type.to_sym
              when :movies
                sync_movies(full_sync: true, page_start: page_start, batch_size: batch_size,
                            minimum_release_date: minimum_release_date)
              when :tv, :series, :serie
                sync_tv_shows(full_sync: true, page_start: page_start, batch_size: batch_size,
                              include_anime: false, minimum_release_date: minimum_release_date)
              when :anime
                sync_anime(full_sync: true, page_start: page_start, batch_size: batch_size,
                           minimum_release_date: minimum_release_date)
              end

    return unless results&.dig(:next_page)
    return if max_pages && results[:next_page] > max_pages.to_i

    self.class.perform_later(media_type: media_type, full_sync: true,
                             page_start: results[:next_page], batch_size: BACKFILL_BATCH_SIZE,
                             max_pages: max_pages, minimum_release_date: minimum_release_date)
  end

  def sync_movies(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC, pages: PAGES_PER_SYNC,
                  minimum_release_date: MINIMUM_RELEASE_DATE)
    results = WorkImporter.call(
      source: :tmdb,
      media_type: :movies,
      pages: full_sync ? batch_size : pages,
      page_start: page_start,
      update_existing: true,
      'primary_release_date.gte': minimum_release_date,
      sort_by: full_sync ? 'release_date.asc' : 'release_date.desc'
    )

    log_results('Movies', results)
    results
  end

  def sync_tv_shows(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC, pages: PAGES_PER_SYNC,
                    include_anime: true, minimum_release_date: MINIMUM_RELEASE_DATE)
    tv_results = WorkImporter.call(
      source: :tmdb,
      media_type: :tv,
      pages: full_sync ? batch_size : pages,
      page_start: page_start,
      import_seasons: true,
      update_existing: true,
      'first_air_date.gte': minimum_release_date,
      sort_by: full_sync ? 'first_air_date.asc' : 'first_air_date.desc'
    )
    log_results('TV Shows', tv_results)

    return tv_results unless include_anime

    anime_results = sync_anime(full_sync: full_sync, page_start: page_start, batch_size: batch_size, pages: pages,
                   minimum_release_date: minimum_release_date)
    tv_results[:next_page] = anime_results[:next_page] if tv_results[:next_page].nil?
    tv_results
  end

  def sync_anime(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC, pages: PAGES_PER_SYNC,
                 minimum_release_date: MINIMUM_RELEASE_DATE)
    results = WorkImporter.call(
      source: :tmdb,
      media_type: :tv,
      pages: full_sync ? batch_size : pages,
      page_start: page_start,
      work_type: 'anime',
      with_genres: '16',
      import_seasons: true,
      update_existing: true,
      'first_air_date.gte': minimum_release_date,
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
