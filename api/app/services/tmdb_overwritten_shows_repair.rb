# frozen_string_literal: true

# Repairs the TMDB TV shows overwritten by the movie sharing their TMDB id: movies and TV shows are numbered
# separately on TMDB, but the movie sync used to find the existing work by TMDB id only, and updated the show with
# the movie (title, synopsis, images, genres, work type...). Such a show is a "movie" with seasons, which kept the
# work type of the show. A show overwritten before its seasons were imported cannot be told from a movie and is
# left out. The TMDB TV sync repairs these shows too (see WorkImporter#overwritten_show).
# Returns the repaired shows: those TMDB failed to return are left for a next run, and those duplicated by a TV
# show with the same TMDB id are left to merge by hand. A dry run returns the shows without requesting TMDB.
class TmdbOverwrittenShowsRepair < ApplicationService
  def initialize(dry_run: true)
    super()
    @dry_run = dry_run
  end

  def call
    shows = Work.movie.where(parent_work_id: nil).where.not(tmdb_id: nil)
                .where(id: Work.where.not(parent_work_id: nil).select(:parent_work_id))
                .includes(:seasons).order(:title).to_a
    return shows if @dry_run

    client = ExternalApis::Tmdb::Client.new
    shows.select { |show| repair(show, client) }
  end

  private

  def repair(show, client)
    tmdb_tv = client.tv_details(show.tmdb_id)
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
    attributes = ExternalApis::Tmdb::Mapper.tv_to_work(tmdb_tv, work_type: show.seasons.first.work_type,
                                                                english_title: english_title(client, tmdb_tv))
                                           .merge(work_type: show.seasons.first.work_type)

    Work.transaction do
      show.update!(attributes.except(:slug, :tmdb_genre_ids).merge(runtime: nil, runtime_synced_at: nil))
      show.genres = Genre.where(tmdb_id: attributes[:tmdb_genre_ids])
      show.seasons.each do |season|
        season.update!(title: ExternalApis::Tmdb::Mapper.season_title(show, season.season_number))
      end
      show.recalculate_global_rating!
    end
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error, ActiveRecord::RecordInvalid => e
    Rails.logger.warn "[TmdbOverwrittenShowsRepair] #{show.slug} (TMDB #{show.tmdb_id}) not repaired: #{e.message}"
    false
  end

  def english_title(client, tmdb_tv)
    return unless ExternalApis::Tmdb::Mapper.english_title_needed?(tmdb_tv, :tv)

    title = client.english_title(:tv, tmdb_tv['id'])
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
    title
  end
end
