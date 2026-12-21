# frozen_string_literal: true

# Imports the seasons of the TMDB TV shows without any: shows created from the admin whose TmdbSeasonsImportJob
# was lost (restart of the app) or failed. Returns the number of shows that got seasons.
class TmdbMissingSeasonsImport < ApplicationService
  def call
    works = Work.tmdb_tv_shows.where.missing(:seasons)
    return 0 unless works.exists?

    client = ExternalApis::Tmdb::Client.new
    works.find_each.count { |work| import(work, client) }
  end

  private

  def import(work, client)
    TmdbSeasonsImporter.call(work: work, tv_details: client.tv_details(work.tmdb_id))
    work.seasons.exists?
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error, ActiveRecord::RecordInvalid,
         ActiveRecord::RecordNotUnique => e
    Rails.logger.warn "[TmdbMissingSeasonsImport] Seasons of #{work.slug} not imported: #{e.message}"
    false
  ensure
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
  end
end
