# frozen_string_literal: true

# Refreshes from TMDB the works of the users' lists, or with a release alert, whose release may still change:
# upcoming works, works without release date and works released recently are refreshed daily, the other ongoing
# works weekly (a show can stay ongoing for years). Their release date, status, rating and images are updated,
# and the TV shows get their new seasons, so that the release notifications (see ReleaseNotifier) rely on up to
# date dates even for the works the TMDB syncs, ranked by popularity, never reach.
# The titles are left as they are: TMDB details may be in another script than the title already chosen.
class TmdbListedWorksRefresh < ApplicationService
  WORK_TYPES = ['movie', 'serie', 'anime'].freeze
  RECENT_RELEASE_DAYS = 30
  ONGOING_REFRESH_DAYS = 7
  REQUEST_DELAY = 0.1

  # @param date [Date] Day of the run
  # @param limit [Integer, nil] Maximum number of works to refresh, all of them when nil
  def initialize(date: Date.current, limit: nil)
    super()
    @date = date
    @limit = limit
  end

  # @return [Hash] Number of works refreshed and of works TMDB failed to return
  def call
    refreshed = works.limit(@limit).find_each.map { refresh(it) }
    { refreshed: refreshed.count(true), failed: refreshed.count(false) }
  end

  private

  def works
    tmdb_works = Work.where(parent_work_id: nil, work_type: WORK_TYPES).where.not(tmdb_id: nil)
    followed = Work.where(id: ListWork.select(:work_id)).or(Work.where(id: ReleaseAlert.select(:work_id)))
    # A season listed or alerted on its own stands for its main work
    tmdb_works.where(id: followed.select(:id))
              .or(tmdb_works.where(id: followed.select(:parent_work_id)))
              .and(due_works)
  end

  def due_works
    ongoing = Work.where(status: ['ongoing', nil])
    Work.where(status: 'upcoming')
        .or(Work.where(release_date: nil))
        .or(Work.where(release_date: (@date - RECENT_RELEASE_DAYS)..))
        .or(ongoing.where(tmdb_refreshed_at: nil))
        .or(ongoing.where(tmdb_refreshed_at: ...(@date - ONGOING_REFRESH_DAYS).end_of_day))
  end

  # Built only when a work is refreshed: building it requires the TMDB token
  def client
    @client ||= ExternalApis::Tmdb::Client.new
  end

  def refresh(work)
    details = work.movie? ? client.movie_details(work.tmdb_id) : client.tv_details(work.tmdb_id)
    work.update!(refreshed_attributes(work, details).merge(tmdb_refreshed_at: Time.current))
    TmdbSeasonsImporter.call(work: work, tv_details: details) unless work.movie?
    true
  # A season may be created at the same time by a TMDB sync running alongside
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    Rails.logger.warn "[TmdbListedWorksRefresh] #{work.title} (TMDB #{work.tmdb_id}): #{e.message}"
    false
  ensure
    sleep(REQUEST_DELAY)
  end

  # Images TMDB no longer knows are kept
  def refreshed_attributes(work, details)
    mapper = ExternalApis::Tmdb::Mapper
    attributes = work.movie? ? mapper.movie_to_work(details) : mapper.tv_to_work(details, work_type: work.work_type)

    attributes.slice(:release_date, :status, :tmdb_rating).merge(attributes.slice(:poster, :banner).compact)
  end
end
