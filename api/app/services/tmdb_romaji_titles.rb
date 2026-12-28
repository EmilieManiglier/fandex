# frozen_string_literal: true

# Adds its romaji titles (see ExternalApis::Tmdb::Mapper.romaji_titles) to a Japanese TMDB work, the only ones
# having any. Returns whether the work got new titles. They only help the search: a work failing its validations
# is left as it is rather than failing the import or the job adding them.
class TmdbRomajiTitles < ApplicationService
  # @param work [Work]
  def self.japanese?(work)
    work.original_language == 'ja' && work.parent_work_id.nil? && work.tmdb_id.present?
  end

  # @param work [Work]
  # @param alternative_titles [Hash, nil] TMDB alternative titles of the work
  def initialize(work:, alternative_titles:)
    super()
    @work = work
    @alternative_titles = alternative_titles
  end

  def call
    return false unless self.class.japanese?(@work)

    @work.add_alternative_titles(ExternalApis::Tmdb::Mapper.romaji_titles(@alternative_titles))
    @work.changed? && @work.save!
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.warn "[TmdbRomajiTitles] #{@work.title} (TMDB #{@work.tmdb_id}): #{e.message}"
    false
  end
end
