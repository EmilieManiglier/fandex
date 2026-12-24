# frozen_string_literal: true

# Fills the runtime of the TMDB movies, series, animes and seasons not synced yet: one request per work.
# A work is synced once its runtime is known, or once it is over without TMDB knowing it. Ongoing and upcoming
# works without runtime are requested again on the next run, since their episodes may not be aired yet.
# Failed requests (e.g. rate limit) are retried on the next run too: the job can be stopped and resumed at will.
class TmdbRuntimeSyncJob < ApplicationJob
  queue_as :tmdb

  WORK_TYPES = ['movie', 'serie', 'anime'].freeze
  FINAL_STATUSES = ['finished', 'cancelled'].freeze
  # TMDB allows around 50 requests per second: staying well below leaves room for the other syncs
  REQUEST_DELAY = 0.05

  # @param limit [Integer, nil] Maximum number of works to request, all the pending works when nil
  # @return [Integer] Number of works whose runtime is now known
  def perform(limit: nil)
    filled_count = pending_works.includes(:parent_work).limit(limit).find_each.count { |work| sync(work) }

    Rails.logger.info "[TmdbRuntimeSyncJob] #{filled_count} runtime(s) filled"
    filled_count
  end

  private

  # Works with a TMDB id, and seasons of a main work with a TMDB id
  def pending_works
    works = Work.where(runtime_synced_at: nil, work_type: WORK_TYPES)
    works.where.not(tmdb_id: nil).or(works.where(parent_work_id: Work.where.not(tmdb_id: nil).select(:id)))
  end

  # Built only when a work is processed: building it requires the TMDB token
  def client
    @client ||= ExternalApis::Tmdb::Client.new
  end

  def sync(work)
    runtime = fetch_runtime(work)
    synced_at = Time.current if runtime || FINAL_STATUSES.include?(work.status)
    # Skips the callbacks: nothing else of the work changes. A runtime TMDB does not know is kept.
    work.update_columns(runtime: runtime || work.runtime, runtime_synced_at: synced_at) # rubocop:disable Rails/SkipsModelValidations
    runtime.present?
  # A work removed from TMDB is marked as synced: it would otherwise be requested again on every run
  rescue ExternalApis::Tmdb::TmdbNotFoundError => e
    Rails.logger.warn "[TmdbRuntimeSyncJob] #{work.title} (work #{work.id}): #{e.message}"
    work.update_columns(runtime_synced_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
    false
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[TmdbRuntimeSyncJob] #{work.title} (work #{work.id}): #{e.message}"
    false
  ensure
    sleep(REQUEST_DELAY)
  end

  def fetch_runtime(work)
    mapper = ExternalApis::Tmdb::Mapper

    if work.parent_work_id?
      mapper.season_runtime(client.tv_season_details(work.parent_work.tmdb_id, work.season_number))
    elsif work.movie?
      mapper.movie_runtime(client.movie_details(work.tmdb_id))
    else
      mapper.tv_runtime(client.tv_details(work.tmdb_id))
    end
  end
end
