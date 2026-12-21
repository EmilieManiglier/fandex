# frozen_string_literal: true

# Creates or updates the seasons of a TMDB TV show from its details. Seasons imported together share the
# progression the main work had: the actions of the main work move once they all exist, even when the import
# stops halfway.
class TmdbSeasonsImporter < ApplicationService
  # @param work [Work] Main work of the TV show
  # @param tv_details [Hash] Details of the TV show returned by TMDB, with its seasons
  # @param include_specials [Boolean] Whether the specials (season 0) are imported
  def initialize(work:, tv_details:, include_specials: false)
    super()
    @work = work
    @tv_details = tv_details
    @include_specials = include_specials
  end

  def call
    first_seasons = !@work.seasons.exists?(season_number: 1..)
    (@tv_details['seasons'] || []).each { save_season(it) }
  ensure
    MainWorkActionsTransfer.call(@work) if first_seasons
  end

  private

  def save_season(season_data)
    return if season_data['season_number'].zero? && !@include_specials

    season_attrs = ExternalApis::Tmdb::Mapper.tv_season_to_work(season_data, @work)
    existing_season = @work.seasons.find_by(season_number: season_attrs[:season_number])

    if existing_season
      existing_season.update!(season_attrs.except(:parent_work_id, :source))
    else
      Work.create!(season_attrs.merge(skip_main_work_actions_transfer: true))
    end
  end
end
