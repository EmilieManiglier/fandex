# frozen_string_literal: true

# Deletes the TMDB works having a sexual content keyword (see ExternalApis::Tmdb::Client::SEXUAL_CONTENT_KEYWORDS),
# imported before these keywords were excluded from the TMDB discovery, and the works of any source in the hentai
# genre. Movie and TV show ids are distinct on TMDB, so each one only matches works of its kind.
# A dry run returns the works without deleting them.
class TmdbSexualContentPurge < ApplicationService
  MAX_TMDB_PAGES = 500
  DISCOVERY_METHODS = { movie: :discover_movies, tv: :discover_tv }.freeze
  HENTAI_GENRE_SLUG = 'hentai'

  def initialize(dry_run: true)
    super()
    @dry_run = dry_run
  end

  def call
    client = ExternalApis::Tmdb::Client.new
    main_works = Work.where(parent_work_id: nil)
    hentai_work_ids = WorkGenre.joins(:genre).where(genres: { slug: HENTAI_GENRE_SLUG }).select(:work_id)
    works = main_works.where(work_type: 'movie', tmdb_id: flagged_tmdb_ids(client, :movie))
                      .or(main_works.where(work_type: ['serie', 'anime'], tmdb_id: flagged_tmdb_ids(client, :tv)))
                      .or(main_works.where(id: hentai_work_ids))
                      .order(:title)
                      .to_a

    works.each(&:destroy!) unless @dry_run
    works
  end

  private

  def flagged_tmdb_ids(client, type)
    (1..MAX_TMDB_PAGES).each_with_object([]) do |page, ids|
      response = client.public_send(
        DISCOVERY_METHODS.fetch(type),
        page: page,
        with_keywords: ExternalApis::Tmdb::Client::SEXUAL_CONTENT_KEYWORD_IDS,
        include_adult: true
      )
      sleep(WorkImporter::TMDB_REQUEST_DELAY)
      ids.concat(response['results'].pluck('id'))
      break ids if page >= response['total_pages'].to_i
    end
  end
end
