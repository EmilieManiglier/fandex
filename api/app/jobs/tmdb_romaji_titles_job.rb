# frozen_string_literal: true

# Adds its romaji titles to a Japanese TMDB work created or linked to TMDB from the admin: the syncs only add those
# of the works they go through. A job lost before it runs is caught up by `rails import:tmdb:romaji_titles`.
class TmdbRomajiTitlesJob < ApplicationJob
  queue_as :tmdb

  # Faraday only retries the timeouts and failed connections: a rate limited request is retried here
  retry_on ExternalApis::Tmdb::TmdbError, Faraday::Error, wait: 1.minute, attempts: 3 do |job, error|
    Rails.logger.warn "[TmdbRomajiTitlesJob] Romaji titles of work #{job.arguments.first[:work_id]} not added: " \
                      "#{error.message}"
  end

  def perform(work_id:)
    work = Work.find_by(id: work_id)
    return unless work && TmdbRomajiTitles.japanese?(work)

    alternative_titles = ExternalApis::Tmdb::Client.new.alternative_titles(work.tmdb_type, work.tmdb_id)
    TmdbRomajiTitles.call(work: work, alternative_titles: alternative_titles)
  end
end
