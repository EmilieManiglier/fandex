# frozen_string_literal: true

# Creates the official TMDB genres, which the importer links to the works by TMDB id, then gives their genres to
# the TMDB works imported while these genres were missing. A genre already created by name (by AniList) is reused
# rather than duplicated: it receives the TMDB id of its namesake.
class TmdbGenreBackfill < ApplicationService
  def call
    client = ExternalApis::Tmdb::Client.new

    { genres: sync_genres(client), works: backfill_works(client) }
  end

  private

  # Movie and TV genres share their ids when they are the same genre (Animation, Drame...)
  def sync_genres(client)
    [:movie, :tv].flat_map { |type| client.genres(type) }.uniq { |genre| genre['id'] }.count do |tmdb_genre|
      sync_genre(tmdb_genre['id'], tmdb_genre['name'])
    end
  end

  def sync_genre(tmdb_id, name)
    return false if Genre.exists?(tmdb_id: tmdb_id)

    namesake = Genre.find_by(slug: name.parameterize)
    return namesake.update!(tmdb_id: tmdb_id) if namesake && namesake.tmdb_id.nil?
    return false if namesake

    Genre.create!(tmdb_id: tmdb_id, name: name)
  end

  def backfill_works(client)
    Work.where(source: 'tmdb', parent_work_id: nil).where.not(tmdb_id: nil).where.missing(:genres)
        .find_each.count do |work|
      tmdb_genre_ids = fetch_genre_ids(client, work)
      next false if tmdb_genre_ids.blank?

      work.genres = Genre.where(tmdb_id: tmdb_genre_ids)
      work.genres.any?
    end
  end

  def fetch_genre_ids(client, work)
    details = work.movie? ? client.movie_details(work.tmdb_id) : client.tv_details(work.tmdb_id)
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
    details['genres']&.pluck('id')
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[TmdbGenreBackfill] Genres of #{work.slug} not fetched: #{e.message}"
    nil
  end
end
