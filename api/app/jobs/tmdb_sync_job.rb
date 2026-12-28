# frozen_string_literal: true

# Job to sync works from TMDB on a scheduled basis
class TmdbSyncJob < ApplicationJob
  class ImportError < StandardError; end

  queue_as :tmdb

  PAGES_PER_SYNC = 5
  BACKFILL_BATCH_SIZE = 10
  MINIMUM_RELEASE_DATE = '1990-01-01'

  # Import errors are raised once every category and batch is done: a work failing to import must not keep the
  # following ones out (e.g. the animes, imported after the series)
  def perform(media_type: :all, full_sync: false, page_start: 1, batch_size: BACKFILL_BATCH_SIZE,
              pages: nil, max_pages: nil, minimum_release_date: MINIMUM_RELEASE_DATE)
    Rails.logger.info "[TmdbSyncJob] Starting sync for #{media_type}"
    @errors_count = Hash.new(0)

    if full_sync
      run_backfill(media_type, page_start: page_start, batch_size: batch_size, max_pages: max_pages,
                               minimum_release_date: minimum_release_date)
    else
      run_sync(media_type, pages: pages || PAGES_PER_SYNC, minimum_release_date: minimum_release_date)
    end

    raise_import_errors
  end

  private

  def run_sync(media_type, pages:, minimum_release_date:)
    case media_type.to_sym
    when :movies
      sync_movies(pages: pages, minimum_release_date: minimum_release_date)
    when :series, :serie
      sync_tv_shows(pages: pages, include_anime: false, minimum_release_date: minimum_release_date)
    when :anime
      sync_anime(pages: pages, minimum_release_date: minimum_release_date)
    when :tv
      sync_tv_shows(pages: pages, minimum_release_date: minimum_release_date)
    when :all
      sync_movies(pages: pages, minimum_release_date: minimum_release_date)
      sync_tv_shows(pages: pages, minimum_release_date: minimum_release_date)
    else
      Rails.logger.error "[TmdbSyncJob] Unknown media type: #{media_type}"
    end

    Rails.logger.info '[TmdbSyncJob] Sync completed'
  end

  def raise_import_errors
    return if @errors_count.empty?

    raise ImportError, @errors_count.map { |category, count| "#{category}: #{count} import errors" }.join(', ')
  end

  def run_backfill(media_type, page_start:, batch_size:, max_pages:, minimum_release_date:)
    if media_type.to_sym == :all
      [:movies, :tv, :anime].each do |type|
        run_backfill(type, page_start: page_start, batch_size: batch_size, max_pages: max_pages,
                           minimum_release_date: minimum_release_date)
      end
      return
    end

    loop do
      break if max_pages && page_start.to_i > max_pages.to_i

      current_batch_size = max_pages ? [batch_size.to_i, max_pages.to_i - page_start.to_i + 1].min : batch_size
      options = { full_sync: true, page_start: page_start, batch_size: current_batch_size,
                  minimum_release_date: minimum_release_date }
      log_batch_start(media_type, page_start, current_batch_size)
      results = run_backfill_batch(media_type, **options)

      next_page = results&.dig(:next_page)
      break unless next_page && next_page > page_start.to_i

      page_start = next_page
    end
  end

  # A batch imports its pages for every country before the next one starts: an interrupted full sync resumes
  # from the first page of the batch it was in
  def log_batch_start(media_type, page_start, batch_size)
    last_page = page_start.to_i + batch_size.to_i - 1
    Rails.logger.info "[TmdbSyncJob] #{media_type} - Pages #{page_start} to #{last_page}, " \
                      "resume with page_start=#{page_start} if interrupted"
  end

  def run_backfill_batch(media_type, **options)
    case media_type.to_sym
    when :movies then sync_movies(**options)
    when :tv, :series, :serie then sync_tv_shows(**options, include_anime: false)
    when :anime then sync_anime(**options)
    end
  end

  def sync_movies(full_sync: false, page_start: 1, batch_size: PAGES_PER_SYNC, pages: PAGES_PER_SYNC,
                  minimum_release_date: MINIMUM_RELEASE_DATE)
    results = WorkImporter.call(
      source: :tmdb,
      media_type: :movies,
      pages: full_sync ? batch_size : pages,
      page_start: page_start,
      update_existing: true,
      'primary_release_date.gte': minimum_release_date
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
      'first_air_date.gte': minimum_release_date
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
      with_origin_country: ExternalApis::Tmdb::Mapper::ANIME_ORIGIN_COUNTRY,
      import_seasons: true,
      update_existing: true,
      'first_air_date.gte': minimum_release_date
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

    @errors_count[category] += results[:errors].count
  end
end
