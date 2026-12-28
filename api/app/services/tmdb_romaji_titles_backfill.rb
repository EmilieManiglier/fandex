# frozen_string_literal: true

# Adds their romaji titles (see TmdbRomajiTitles) to the Japanese TMDB works imported before the syncs added them:
# one request per work. Returns the number of works given new titles.
class TmdbRomajiTitlesBackfill < ApplicationService
  def call
    client = ExternalApis::Tmdb::Client.new
    Work.where(parent_work_id: nil, original_language: 'ja').where.not(tmdb_id: nil)
        .find_each.count { add_titles(it, client) }
  end

  private

  def add_titles(work, client)
    TmdbRomajiTitles.call(work: work, alternative_titles: client.alternative_titles(work.tmdb_type, work.tmdb_id))
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[TmdbRomajiTitlesBackfill] #{work.title} (TMDB #{work.tmdb_id}): #{e.message}"
    false
  ensure
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
  end
end
