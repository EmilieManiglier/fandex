# frozen_string_literal: true

# Service to import works from external APIs (TMDB, etc.)
# Handles deduplication and updates of existing records
class WorkImporter < ApplicationService
  attr_reader :source, :options

  # @param source [Symbol] :tmdb
  # @param options [Hash] Import options (pages, filters, etc.)
  def initialize(source:, **options)
    super()
    @source = source
    @options = options
  end

  def call
    case source
    when :tmdb
      import_from_tmdb
    else
      raise ArgumentError, "Unknown source: #{source}"
    end
  end

  private

  def import_from_tmdb
    results = { imported: 0, updated: 0, skipped: 0, errors: [] }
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
    client = ExternalApis::Tmdb::Client.new
    pages = options[:pages] || 1

    (1..pages).each do |page|
      Rails.logger.info "[WorkImporter] Fetching TMDB movies page #{page}/#{pages}"
      response = client.discover_movies(page: page, **discovery_options)

      response['results'].each do |tmdb_movie|
        import_tmdb_movie(tmdb_movie, results)
      end

      # Respect rate limits
      sleep(0.25) if page < pages
    end
  end

  def import_tmdb_movie(tmdb_movie, results)
    attributes = ExternalApis::Tmdb::Mapper.movie_to_work(tmdb_movie)
    tmdb_genre_ids = attributes.delete(:tmdb_genre_ids)
    tmdb_collection = attributes.delete(:tmdb_collection)
    existing = Work.find_by(tmdb_id: tmdb_movie['id'])

    if existing
      if options[:update_existing]
        assign_franchise_to_work(existing, tmdb_collection)
        existing.update!(attributes.except(:slug))
        assign_genres_to_work(existing, tmdb_genre_ids)
        results[:updated] += 1
        Rails.logger.info "[WorkImporter] Updated: #{existing.title}"
      else
        results[:skipped] += 1
      end
    else
      work = Work.new(attributes)
      assign_franchise_to_work(work, tmdb_collection)
      work.save!
      assign_genres_to_work(work, tmdb_genre_ids)
      results[:imported] += 1
      Rails.logger.info "[WorkImporter] Imported: #{attributes[:title]}"
    end
  rescue ActiveRecord::RecordInvalid => e
    results[:errors] << { tmdb_id: tmdb_movie['id'], title: tmdb_movie['title'], error: e.message }
    Rails.logger.error "[WorkImporter] Error importing #{tmdb_movie['title']}: #{e.message}"
  end

  def import_tmdb_tv(results)
    client = ExternalApis::Tmdb::Client.new
    pages = options[:pages] || 1

    (1..pages).each do |page|
      Rails.logger.info "[WorkImporter] Fetching TMDB TV shows page #{page}/#{pages}"
      response = client.discover_tv(page: page, **discovery_options)

      response['results'].each do |tmdb_tv|
        import_tmdb_tv_show(tmdb_tv, results, client)
      end

      sleep(0.25) if page < pages
    end
  end

  def import_tmdb_tv_show(tmdb_tv, results, client)
    work_type = options[:work_type] || 'serie'
    attributes = ExternalApis::Tmdb::Mapper.tv_to_work(tmdb_tv, work_type: work_type)
    tmdb_genre_ids = attributes.delete(:tmdb_genre_ids)
    existing = Work.find_by(tmdb_id: tmdb_tv['id'])

    if existing
      if options[:update_existing]
        existing.update!(attributes.except(:slug))
        assign_genres_to_work(existing, tmdb_genre_ids)
        import_seasons_for_work(existing, client) if options[:import_seasons]
        results[:updated] += 1
        Rails.logger.info "[WorkImporter] Updated: #{existing.title}"
      else
        results[:skipped] += 1
      end
    else
      work = Work.create!(attributes)
      assign_genres_to_work(work, tmdb_genre_ids)
      import_seasons_for_work(work, client) if options[:import_seasons]
      results[:imported] += 1
      Rails.logger.info "[WorkImporter] Imported: #{attributes[:title]}"
    end
  rescue ActiveRecord::RecordInvalid => e
    results[:errors] << { tmdb_id: tmdb_tv['id'], title: tmdb_tv['name'], error: e.message }
    Rails.logger.error "[WorkImporter] Error importing #{tmdb_tv['name']}: #{e.message}"
  end

  def import_seasons_for_work(work, client)
    return unless work.tmdb_id

    tv_details = client.tv_details(work.tmdb_id)
    seasons_data = tv_details['seasons'] || []

    seasons_data.each do |season_data|
      # Skip season 0 (specials) unless explicitly requested
      next if season_data['season_number'].zero? && !options[:include_specials]

      season_attrs = ExternalApis::Tmdb::Mapper.tv_season_to_season(season_data)
      existing_season = work.seasons.find_by(number: season_attrs[:number])

      if existing_season
        existing_season.update!(season_attrs)
      else
        work.seasons.create!(season_attrs)
      end
    end
  rescue ExternalApis::Tmdb::TmdbError => e
    Rails.logger.error "[WorkImporter] Error importing seasons for #{work.title}: #{e.message}"
  end

  # Associate genres with a work based on TMDB genre IDs
  # @param work [Work] The work to assign genres to
  # @param tmdb_genre_ids [Array<Integer>] Array of TMDB genre IDs
  def assign_genres_to_work(work, tmdb_genre_ids)
    return if tmdb_genre_ids.blank?

    genres = Genre.where(tmdb_id: tmdb_genre_ids)
    work.genres = genres
  end

  # Associate franchise with a work based on TMDB collection data
  # @param work [Work] The work to assign franchise to
  # @param tmdb_collection [Hash, nil] TMDB collection data { id, name, poster_path, backdrop_path }
  def assign_franchise_to_work(work, tmdb_collection)
    return if tmdb_collection.blank?

    franchise = Franchise.find_or_create_from_tmdb(tmdb_collection)
    work.franchise = franchise if franchise
  end

  def discovery_options
    options.slice(:sort_by, :year, :first_air_date_year, :with_genres)
  end
end
