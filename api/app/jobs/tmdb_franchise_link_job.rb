# frozen_string_literal: true

# Links TMDB movies without franchise to the franchise of their TMDB collection.
# Without work ids, every TMDB movie without franchise is processed (backfill of the existing catalog).
class TmdbFranchiseLinkJob < ApplicationJob
  queue_as :tmdb

  def perform(work_ids: nil)
    works = Work.movie.where(franchise_id: nil, parent_work_id: nil).where.not(tmdb_id: nil)
    works = works.where(id: work_ids) unless work_ids.nil?

    linked_count = works.find_each.count { |work| link(work) }

    Rails.logger.info "[TmdbFranchiseLinkJob] #{linked_count} movie(s) linked to a franchise"
    linked_count
  end

  private

  # Built only when a movie is processed: building it requires the TMDB token
  def client
    @client ||= ExternalApis::Tmdb::Client.new
  end

  def link(work)
    TmdbFranchiseLinker.call(work: work, client: client).present?
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error, ActiveRecord::RecordInvalid => e
    Rails.logger.warn "[TmdbFranchiseLinkJob] #{work.title} (TMDB #{work.tmdb_id}): #{e.message}"
    false
  ensure
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
  end
end
