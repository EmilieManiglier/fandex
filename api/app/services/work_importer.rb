# frozen_string_literal: true

# Service to import works from external APIs (TMDB for movies, series and animes, AniList for mangas and manhwas)
# Handles deduplication and updates of existing records
class WorkImporter < ApplicationService
  MAX_TMDB_PAGES = 100
  TMDB_REQUEST_DELAY = 0.25
  ALLOWED_ORIGIN_COUNTRIES = 'US|FR|JP|KR'
  EXCLUDED_TV_GENRE_IDS = '10762|10767|10764' # Exclude TV Genres Kids, News, Talk Show
  # TMDB rarely flags softcore films as adult: requiring a few votes keeps them out of the popularity ranking
  MIN_TMDB_MOVIE_VOTES = 20
  MAX_ANILIST_PAGES = 100
  # AniList allows 30 to 90 requests per minute depending on its load
  ANILIST_REQUEST_DELAY = 2.1
  ANILIST_COUNTRIES = { manga: 'JP', manhwa: 'KR' }.freeze

  attr_reader :source, :options

  def initialize(source:, **options)
    super()
    @source = source
    @options = options
  end

  def call
    case source
    when :tmdb
      import_from_tmdb
    when :anilist
      import_from_anilist
    else
      raise ArgumentError, "Unknown source: #{source}"
    end
  end

  private

  def import_from_tmdb
    results = { imported: 0, updated: 0, skipped: 0, errors: [], next_page: nil }
    media_type = options[:media_type] || :movies

    case media_type
    when :movies
      import_tmdb_movies(results)
    when :tv
      import_tmdb_tv(results)
    end

    results
  end

  def import_tmdb_movies(results)
    import_tmdb_pages(:discover_movies, results) do |movie, client|
      import_tmdb_movie(movie, results, client)
    end
  end

  def import_tmdb_movie(tmdb_movie, results, client)
    return results[:skipped] += 1 if excluded?(:tmdb_movie, tmdb_movie['id'])

    existing = Work.with_tmdb_id(tmdb_movie['id'], :movie).first
    return results[:skipped] += 1 if existing && !options[:update_existing]

    english_title = tmdb_english_title(client, :movie, tmdb_movie, existing)
    attributes = ExternalApis::Tmdb::Mapper.movie_to_work(tmdb_movie, english_title: english_title)
                                           .except(:tmdb_collection)
    tmdb_genre_ids = attributes.delete(:tmdb_genre_ids)

    if existing
      update_tmdb_work!(existing, attributes)
      assign_genres_to_work(existing, tmdb_genre_ids)
      results[:updated] += 1
    else
      work = Work.create!(attributes)
      assign_genres_to_work(work, tmdb_genre_ids)
      link_tmdb_franchise(work, client)
      add_movie_romaji_titles(work, client)
      results[:imported] += 1
      register_potential_duplicate(work)
    end
  # A work may be created at the same time by another TMDB sync (e.g. the daily releases sync during the monthly one)
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    results[:errors] << { tmdb_id: tmdb_movie['id'], title: tmdb_movie['title'], error: e.message }
  end

  def import_tmdb_tv(results)
    import_tmdb_pages(:discover_tv, results) do |show, client|
      import_tmdb_tv_show(show, results, client)
    end
  end

  def import_tmdb_pages(discovery_method, results)
    client = ExternalApis::Tmdb::Client.new
    options.fetch(:with_origin_country, ALLOWED_ORIGIN_COUNTRIES).split('|').each do |country|
      import_tmdb_country(client, discovery_method, country, results) { |entry| yield entry, client }
    end
  end

  def tmdb_page_range(total_pages)
    page_start = [options[:page_start].to_i, 1].max
    pages = options[:pages] || 1
    page_end = pages == :all ? total_pages : [page_start + pages.to_i - 1, total_pages].min
    page_start..page_end
  end

  def import_tmdb_country(client, discovery_method, country, results, &)
    filters = discovery_options(discovery_method).merge(with_origin_country: country)
    page_start = [options[:page_start].to_i, 1].max
    first_response = client.public_send(discovery_method, page: page_start, **filters)
    total_pages = [first_response['total_pages'].to_i, MAX_TMDB_PAGES].min
    page_range = tmdb_page_range(total_pages)

    page_range.each do |page|
      Rails.logger.info "[WorkImporter] Fetching TMDB #{discovery_method} #{country} page #{page}/#{total_pages}"
      response = page == page_start ? first_response : client.public_send(discovery_method, page: page, **filters)
      sleep(TMDB_REQUEST_DELAY)
      entries = response['results']
      return nil if entries.empty?

      entries.each(&)
    end

    if page_range.end < total_pages
      results[:next_page] = [results[:next_page], page_range.end + 1].compact.max
    end
  end

  def import_tmdb_tv_show(tmdb_tv, results, client)
    return results[:skipped] += 1 if excluded?(:tmdb_tv, tmdb_tv['id'])

    existing = Work.with_tmdb_id(tmdb_tv['id'], :tv).first || overwritten_show(tmdb_tv['id'])
    return results[:skipped] += 1 if existing && !options[:update_existing]

    english_title = tmdb_english_title(client, :tv, tmdb_tv, existing)
    attributes = ExternalApis::Tmdb::Mapper.tv_to_work(tmdb_tv, work_type: options[:work_type] || 'serie',
                                                                english_title: english_title)
    tmdb_genre_ids = attributes.delete(:tmdb_genre_ids)

    if existing
      update_tmdb_show!(existing, attributes)
      assign_genres_to_work(existing, tmdb_genre_ids)
      import_seasons_for_work(existing, client) if options[:import_seasons]
      results[:updated] += 1
    else
      work = Work.create!(attributes)
      assign_genres_to_work(work, tmdb_genre_ids)
      import_seasons_for_work(work, client) if options[:import_seasons]
      results[:imported] += 1
      register_potential_duplicate(work)
    end
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    results[:errors] << { tmdb_id: tmdb_tv['id'], title: tmdb_tv['name'], error: e.message }
  end

  # The alternative titles already known (added by an admin, romaji titles...) are kept: TMDB ones are added
  def update_tmdb_work!(work, attributes)
    work.assign_attributes(attributes.except(:slug, :alternative_titles))
    work.add_alternative_titles(attributes[:alternative_titles])
    work.save!
  end

  # A show overwritten by the movie sharing its TMDB id gets its own data back: the runtime and the titles of the
  # movie are dropped, the runtime being synced again
  def update_tmdb_show!(show, attributes)
    return update_tmdb_work!(show, attributes) unless show.movie?

    show.alternative_titles = []
    update_tmdb_work!(show, attributes.merge(runtime: nil, runtime_synced_at: nil))
  end

  # Movies need one more request for their romaji titles, whereas TV shows get them with the details requested for
  # their seasons
  def add_movie_romaji_titles(work, client)
    return unless TmdbRomajiTitles.japanese?(work)

    TmdbRomajiTitles.call(work: work, alternative_titles: client.alternative_titles(:movie, work.tmdb_id))
    sleep(TMDB_REQUEST_DELAY)
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[WorkImporter] Romaji titles of #{work.title} not imported: #{e.message}"
  end

  # Loaded once per source: an import goes through thousands of works
  def excluded?(source, external_id)
    @excluded_ids ||= Hash.new { |ids, key| ids[key] = ExcludedWork.external_ids(key) }
    @excluded_ids[source].include?(external_id)
  end

  # A show overwritten by the movie sharing its TMDB id, when the movie sync found works by TMDB id only: a
  # "movie" with seasons. Updated as a TV show, it gets its own data and work type back.
  def overwritten_show(tmdb_id)
    Work.with_tmdb_id(tmdb_id, :movie).where(id: Work.where.not(parent_work_id: nil).select(:parent_work_id)).first
  end

  # One more request, only for the works without a readable French title. An existing work keeps its title
  # when it was already readable for the same original title, or when TMDB fails to return the English one:
  # a transient error must not bring it back to its original script.
  def tmdb_english_title(client, type, entry, existing)
    mapper = ExternalApis::Tmdb::Mapper
    return unless mapper.english_title_needed?(entry, type)

    original_title = entry[mapper::TITLE_KEYS.fetch(type).last]
    return existing.title if existing && mapper.readable_title?(existing.title) &&
                             existing.alternative_titles.include?(original_title)

    title = client.english_title(type, entry['id'])
    sleep(TMDB_REQUEST_DELAY)
    title
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[WorkImporter] English title of TMDB #{type} #{entry['id']} not fetched: #{e.message}"
    existing&.title
  end

  def import_seasons_for_work(work, client)
    return unless work.tmdb_id

    tv_details = client.tv_details(work.tmdb_id, append_to_response: 'alternative_titles')
    sleep(TMDB_REQUEST_DELAY)
    TmdbRomajiTitles.call(work: work, alternative_titles: tv_details['alternative_titles'])
    TmdbSeasonsImporter.call(work: work, tv_details: tv_details, include_specials: options[:include_specials])
  rescue ExternalApis::Tmdb::TmdbError => e
    Rails.logger.error "[WorkImporter] Error importing seasons for #{work.title}: #{e.message}"
  end

  def import_from_anilist
    results = { imported: 0, updated: 0, skipped: 0, errors: [], next_page: nil }
    country = ANILIST_COUNTRIES.fetch(options.fetch(:work_type, :manga).to_sym)
    client = ExternalApis::Anilist::Client.new
    page_start = [options[:page_start].to_i, 1].max
    page_end = page_start + [options.fetch(:pages, 1).to_i, MAX_ANILIST_PAGES].min - 1

    (page_start..page_end).each do |page|
      Rails.logger.info "[WorkImporter] Fetching AniList #{country} page #{page}/#{page_end}"
      response = client.popular_manga(country: country, page: page)
      sleep(ANILIST_REQUEST_DELAY)
      response['media'].each { |media| import_anilist_manga(media, results) }
      break unless response.dig('pageInfo', 'hasNextPage')

      results[:next_page] = page + 1 if page == page_end
    end

    results
  end

  def import_anilist_manga(media, results)
    return results[:skipped] += 1 if excluded?(:anilist, media['id'])

    attributes = ExternalApis::Anilist::Mapper.manga_to_work(media)
    genre_names = attributes.delete(:genre_names)
    existing = Work.find_by(anilist_id: media['id'])

    if existing
      return results[:skipped] += 1 unless options[:update_existing]

      existing.update!(attributes.except(:slug, :global_rating, *admin_edited_attributes(existing)))
      assign_genres_by_name(existing, genre_names)
      results[:updated] += 1
    else
      work = Work.create!(attributes)
      assign_genres_by_name(work, genre_names)
      results[:imported] += 1
      register_potential_duplicate(work)
    end
  rescue ActiveRecord::RecordInvalid => e
    results[:errors] << { anilist_id: media['id'], title: attributes&.dig(:title), error: e.message }
  end

  # The authors and keywords edited by an admin are kept
  def admin_edited_attributes(work)
    [(:crew_members if work.credits_edited_at), (:keywords if work.keywords_edited_at)].compact
  end

  def assign_genres_by_name(work, genre_names)
    return if genre_names.blank?

    work.genres = genre_names.map { |name| Genre.find_or_create_by!(slug: name.parameterize) { |g| g.name = name } }
  end

  def assign_genres_to_work(work, tmdb_genre_ids)
    return if tmdb_genre_ids.blank?

    work.genres = Genre.where(tmdb_id: tmdb_genre_ids)
  end

  # Only new movies are linked here (one more request each): existing ones are handled by TmdbFranchiseLinkJob
  def link_tmdb_franchise(work, client)
    TmdbFranchiseLinker.call(work: work, client: client)
    sleep(TMDB_REQUEST_DELAY)
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error, ActiveRecord::RecordInvalid => e
    Rails.logger.warn "[WorkImporter] Franchise of #{work.title} not linked: #{e.message}"
  end

  def register_potential_duplicate(work)
    Work.where(work_type: work.work_type, source: :manual).where.not(id: work.id).find_each do |candidate|
      next unless similar_titles?(work.title, candidate.title)

      work_ids = [work.id, candidate.id].sort
      WorkDuplicate.find_or_create_by!(work_id: work_ids.first, duplicate_work_id: work_ids.last)
    end
  end

  def similar_titles?(first_title, second_title)
    first_tokens = normalize_title(first_title).split
    second_tokens = normalize_title(second_title).split
    return false if first_tokens.empty? || second_tokens.empty?
    return true if first_tokens == second_tokens

    shorter, longer = [first_tokens, second_tokens].sort_by(&:length)
    (shorter - longer).empty? && (longer - shorter).length <= 2
  end

  def normalize_title(title)
    title.to_s.downcase.parameterize(separator: ' ')
  end

  # Always ranked by popularity: within a release window (see TmdbReleasesSyncJob), the most awaited works first
  def discovery_options(discovery_method)
    filters = options.slice(
      :year,
      :first_air_date_year,
      :with_genres,
      :with_release_type,
      :'primary_release_date.gte',
      :'primary_release_date.lte',
      :'first_air_date.gte',
      # Shows with an episode aired in the window, e.g. a new season of an old show
      :'air_date.gte',
      :'air_date.lte'
    ).merge(
      sort_by: 'popularity.desc',
      include_adult: false,
      without_keywords: ExternalApis::Tmdb::Client::SEXUAL_CONTENT_KEYWORD_IDS
    )
    return filters.merge(without_genres: EXCLUDED_TV_GENRE_IDS) if discovery_method == :discover_tv

    # Upcoming movies have no votes yet: the releases sync keeps the softcore films out otherwise
    min_votes = options.fetch(:min_movie_votes, MIN_TMDB_MOVIE_VOTES)
    min_votes ? filters.merge('vote_count.gte': min_votes) : filters
  end
end
