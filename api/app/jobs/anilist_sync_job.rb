# frozen_string_literal: true

# Job to sync the most popular mangas and manhwas from AniList on a scheduled basis
class AnilistSyncJob < ApplicationJob
  class ImportError < StandardError; end

  queue_as :anilist

  WORK_TYPES = [:manga, :manhwa].freeze
  DEFAULT_PAGES = 20

  def perform(work_type:, pages: DEFAULT_PAGES, page_start: 1)
    Rails.logger.info "[AnilistSyncJob] Starting sync for #{work_type}"

    results = WorkImporter.call(
      source: :anilist,
      work_type: work_type.to_sym,
      pages: pages,
      page_start: page_start,
      update_existing: true
    )

    log_results(work_type, results)
    results
  end

  private

  def log_results(work_type, results)
    Rails.logger.info "[AnilistSyncJob] #{work_type} - Imported: #{results[:imported]}, " \
                      "Updated: #{results[:updated]}, Skipped: #{results[:skipped]}, " \
                      "Errors: #{results[:errors].count}"

    return if results[:errors].empty?

    results[:errors].each do |error|
      Rails.logger.warn "[AnilistSyncJob] #{work_type} error - #{error[:title]}: #{error[:error]}"
    end

    raise ImportError, "#{work_type}: #{results[:errors].count} import errors"
  end
end
