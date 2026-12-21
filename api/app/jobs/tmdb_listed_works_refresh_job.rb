# frozen_string_literal: true

# Refreshes from TMDB the works of the users' lists whose release may still change (see TmdbListedWorksRefresh)
class TmdbListedWorksRefreshJob < ApplicationJob
  queue_as :tmdb

  def perform(limit: nil)
    results = TmdbListedWorksRefresh.call(limit: limit)

    Rails.logger.info "[TmdbListedWorksRefreshJob] #{results[:refreshed]} work(s) refreshed, " \
                      "#{results[:failed]} failed"
    results
  end
end
