# frozen_string_literal: true

# Fills the cast, crew and keywords of the TMDB movies, series and animes: one request per main work, seasons
# display the credits of their main work. Works never synced come first. Ongoing and upcoming works are synced
# again once their credits are stale, since their cast grows with their episodes.
# Failed requests (e.g. rate limit) are retried on the next run: the job can be stopped and resumed at will.
class TmdbCreditsSyncJob < ApplicationJob
  queue_as :tmdb

  WORK_TYPES = ['movie', 'serie', 'anime'].freeze
  FINAL_STATUSES = ['finished', 'cancelled'].freeze
  STALE_AFTER = 25.days
  # TMDB allows around 50 requests per second: staying well below leaves room for the other syncs
  REQUEST_DELAY = 0.05

  # @param limit [Integer, nil] Maximum number of works to request, all the pending works when nil
  # @return [Integer] Number of works synced
  def perform(limit: nil)
    work_ids = pending_works.order(Work.arel_table[:credits_synced_at].asc.nulls_first).limit(limit).pluck(:id)
    synced_count = Work.where(id: work_ids).find_each.count { |work| sync(work) }

    Rails.logger.info "[TmdbCreditsSyncJob] #{synced_count} work(s) synced"
    synced_count
  end

  private

  def pending_works
    # Nothing left to sync once an admin edited both the credits and the keywords
    works = Work.where(work_type: WORK_TYPES, parent_work_id: nil).where.not(tmdb_id: nil)
                .where('works.credits_edited_at IS NULL OR works.keywords_edited_at IS NULL')
    works.where(credits_synced_at: nil)
         .or(works.where.not(status: FINAL_STATUSES).where(credits_synced_at: ...STALE_AFTER.ago))
  end

  # Built only when a work is processed: building it requires the TMDB token
  def client
    @client ||= ExternalApis::Tmdb::Client.new
  end

  def sync(work)
    # Skips the callbacks (nothing else of the work changes): the search column is computed here instead
    work.update_columns(synced_attributes(work).merge(credits_synced_at: Time.current)) # rubocop:disable Rails/SkipsModelValidations
    true
  # A work removed from TMDB is marked as synced: it would otherwise be requested again on every run
  rescue ExternalApis::Tmdb::TmdbNotFoundError => e
    Rails.logger.warn "[TmdbCreditsSyncJob] #{work.title} (work #{work.id}): #{e.message}"
    work.update_columns(credits_synced_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
    false
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[TmdbCreditsSyncJob] #{work.title} (work #{work.id}): #{e.message}"
    false
  ensure
    sleep(REQUEST_DELAY)
  end

  # What an admin edited (credits or keywords) is kept
  def synced_attributes(work)
    mapper = ExternalApis::Tmdb::Mapper
    details = client.details_with_credits(work.tmdb_type, work.tmdb_id)
    return mapper.credits(details, work.tmdb_type).slice(:keywords) if work.credits_edited_at

    attributes = mapper.credits(details, work.tmdb_type, english_details: english_details(work, details))
    attributes[:search_people] = WorkSearchPeople.document(**attributes.slice(:cast_members, :crew_members))
    work.keywords_edited_at ? attributes.except(:keywords) : attributes
  end

  # One more request, only for the works with people named in a non-latin script (mostly animes)
  def english_details(work, details)
    return unless ExternalApis::Tmdb::Mapper.english_names_needed?(details, work.tmdb_type)

    sleep(REQUEST_DELAY)
    client.details_with_credits(work.tmdb_type, work.tmdb_id, language: 'en-US')
  end
end
