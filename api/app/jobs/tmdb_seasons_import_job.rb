# frozen_string_literal: true

# Imports the seasons of a TMDB TV show created or linked to TMDB from the admin: the TMDB sync only imports
# those of the shows TMDB discovers. A job lost before it runs is caught up by TmdbMissingSeasonsImport.
class TmdbSeasonsImportJob < ApplicationJob
  queue_as :tmdb

  # Faraday only retries the timeouts and failed connections: a rate limited request is retried here
  retry_on ExternalApis::Tmdb::TmdbError, Faraday::Error, wait: 1.minute, attempts: 3 do |job, error|
    Rails.logger.warn "[TmdbSeasonsImportJob] Seasons of work #{job.arguments.first[:work_id]} not imported: " \
                      "#{error.message}"
  end

  def perform(work_id:)
    work = Work.find_by(id: work_id)
    return unless work&.tmdb_tv_show?

    TmdbSeasonsImporter.call(work: work, tv_details: ExternalApis::Tmdb::Client.new.tv_details(work.tmdb_id))
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    # RecordNotUnique: the TMDB sync created the same season meanwhile
    Rails.logger.warn "[TmdbSeasonsImportJob] Seasons of work #{work_id} not imported: #{e.message}"
  end
end
