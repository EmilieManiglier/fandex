# frozen_string_literal: true

# Searches a title on the external API matching the work type (TMDB for movies, series and animes,
# AniList for mangas and manhwas) and returns Work attributes ready to prefill the admin form.
# Nothing is saved.
class ExternalWorkSearch < ApplicationService
  class SearchError < StandardError; end

  LIMIT = 10
  # Extra AniList results compensate for the works of other countries filtered out
  ANILIST_FETCH_LIMIT = 25
  ANILIST_COUNTRIES = WorkImporter::ANILIST_COUNTRIES.values.freeze
  TMDB_WORK_TYPES = ['movie', 'serie', 'anime'].freeze
  ANILIST_WORK_TYPES = ['manga', 'manhwa'].freeze
  WORK_TYPES = (TMDB_WORK_TYPES + ANILIST_WORK_TYPES).freeze
  RESULT_ATTRIBUTES = [
    :title, :alternative_titles, :synopsis, :poster, :banner, :work_type, :status, :release_date,
    :release_year, :original_language, :chapter_count, :tmdb_id, :tmdb_rating, :anilist_id, :anilist_rating
  ].freeze

  def initialize(query:, work_type:)
    super()
    @query = query.to_s.strip
    @work_type = work_type.to_s
  end

  def call
    raise ArgumentError, "Unknown work type: #{@work_type}" unless WORK_TYPES.include?(@work_type)

    results = TMDB_WORK_TYPES.include?(@work_type) ? search_tmdb : search_anilist
    with_existing_works(results)
  rescue ExternalApis::Tmdb::TmdbError, ExternalApis::Anilist::AnilistError, Faraday::Error => e
    raise SearchError, e.message
  end

  private

  def search_tmdb
    client = ExternalApis::Tmdb::Client.new
    entries = @work_type == 'movie' ? client.search_movies(@query) : client.search_tv(@query)
    attributes_list = entries.fetch('results', []).first(LIMIT).map { |entry| tmdb_attributes(entry, client) }
    genre_ids_by_tmdb_id = Genre.where(tmdb_id: attributes_list.flat_map { |attributes| attributes[:tmdb_genre_ids] })
                                .pluck(:tmdb_id, :id).to_h

    attributes_list.map do |attributes|
      genre_ids = attributes.delete(:tmdb_genre_ids).filter_map { |tmdb_id| genre_ids_by_tmdb_id[tmdb_id] }
      build_result(attributes, source: 'tmdb', genre_ids: genre_ids, custom_genres: [])
    end
  end

  def tmdb_attributes(entry, client)
    mapper = ExternalApis::Tmdb::Mapper
    type = @work_type == 'movie' ? :movie : :tv
    english_title = (client.english_title(type, entry['id']) if mapper.english_title_needed?(entry, type))
    return mapper.movie_to_work(entry, english_title: english_title) if type == :movie

    # The admin chose the work type: it prevails over the anime detection of the mapper
    mapper.tv_to_work(entry, work_type: @work_type, english_title: english_title).merge(work_type: @work_type)
  end

  # Searches every supported country: the admin may not know if a title is a manga or a manhwa,
  # the work type of each result is deduced from its country of origin
  def search_anilist
    medias = anilist_client.search_manga(@query, limit: ANILIST_FETCH_LIMIT)
                           .select { |media| ANILIST_COUNTRIES.include?(media['countryOfOrigin']) }
                           .first(LIMIT)
    attributes_list = medias.map { |media| ExternalApis::Anilist::Mapper.manga_to_work(media) }
    genre_slugs = attributes_list.flat_map { |attributes| attributes[:genre_names] }.map(&:parameterize).uniq
    genre_ids_by_slug = Genre.where(slug: genre_slugs).pluck(:slug, :id).to_h

    attributes_list.map do |attributes|
      genre_names = attributes.delete(:genre_names)
      known_names, custom_genres = genre_names.partition { |name| genre_ids_by_slug.key?(name.parameterize) }
      genre_ids = known_names.map { |name| genre_ids_by_slug[name.parameterize] }
      build_result(attributes, source: 'anilist', genre_ids: genre_ids, custom_genres: custom_genres)
    end
  end

  # No retry: an admin is waiting for the response, a rate limited search must fail fast
  def anilist_client
    ExternalApis::Anilist::Client.new(retries: 0)
  end

  def build_result(attributes, source:, genre_ids:, custom_genres:)
    attributes.slice(*RESULT_ATTRIBUTES)
              .merge(source: source, genre_ids: genre_ids, custom_genres: custom_genres)
  end

  # Flags the results already in the catalog, so the admin can open them instead of creating a duplicate
  def with_existing_works(results)
    id_column = results.first&.dig(:source) == 'anilist' ? :anilist_id : :tmdb_id
    slugs = Work.where(id_column => results.pluck(id_column)).pluck(id_column, :slug).to_h

    results.map { |result| result.merge(existing_work_slug: slugs[result[id_column]]) }
  end
end
