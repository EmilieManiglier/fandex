# frozen_string_literal: true

namespace :import do
  namespace :tmdb do
    desc 'Import movies from TMDB discover endpoint'
    task :movies, [:pages] => :environment do |_task, args|
      pages = (args[:pages] || 1).to_i

      results = WorkImporter.call(
        source: :tmdb,
        media_type: :movies,
        pages: pages,
        update_existing: false
      )

      print_results(results)
    end

    desc 'Import TV shows from TMDB discover endpoint'
    task :tv, [:pages] => :environment do |_task, args|
      pages = (args[:pages] || 1).to_i

      results = WorkImporter.call(
        source: :tmdb,
        media_type: :tv,
        pages: pages,
        import_seasons: true,
        update_existing: false
      )

      print_results(results)
    end

    desc 'Import anime from TMDB (Animation genre + Japanese origin)'
    task :anime, [:pages] => :environment do |_task, args|
      pages = (args[:pages] || 1).to_i

      puts "Importing #{pages} page(s) of anime from TMDB..."

      # Genre 16 = Animation, with Japanese origin filtering done in mapper
      results = WorkImporter.call(
        source: :tmdb,
        media_type: :tv,
        pages: pages,
        work_type: 'anime',
        with_genres: '16',
        import_seasons: true,
        update_existing: false
      )

      print_results(results)
    end

    desc 'Update existing works from TMDB'
    task update: :environment do
      tmdb_works = Work.where(source: 'tmdb').where.not(tmdb_id: nil)
      client = ExternalApis::Tmdb::Client.new
      results = { updated: 0, errors: [] }

      tmdb_works.find_each do |work|
        tmdb_data = fetch_tmdb_data(client, work)
        next unless tmdb_data

        attributes = map_tmdb_data(tmdb_data, work)
        work.update!(attributes.except(:slug))
        results[:updated] += 1
        puts "Updated: #{work.title}"
      rescue StandardError => e
        results[:errors] << { id: work.id, title: work.title, error: e.message }
        puts "Error updating #{work.title}: #{e.message}"
      end

      puts "\n=== Update Complete ==="
      puts "Updated: #{results[:updated]}"
      puts "Errors: #{results[:errors].count}"
    end

    desc 'Import a specific movie by TMDB ID'
    task :movie, [:tmdb_id] => :environment do |_task, args|
      tmdb_id = args[:tmdb_id].to_i
      abort 'Please provide a TMDB ID: rails import:tmdb:movie[12345]' if tmdb_id.zero?

      puts "Importing movie with TMDB ID: #{tmdb_id}..."

      client = ExternalApis::Tmdb::Client.new
      tmdb_movie = client.movie_details(tmdb_id)

      if Work.exists?(tmdb_id: tmdb_id)
        puts "Work with TMDB ID #{tmdb_id} already exists"
      else
        attributes = ExternalApis::Tmdb::Mapper.movie_to_work(tmdb_movie)
        work = Work.create!(attributes)
        puts "Imported: #{work.title}"
      end
    rescue ExternalApis::Tmdb::TmdbError => e
      puts "Error: #{e.message}"
    end

    desc 'Import a specific TV show by TMDB ID'
    task :show, [:tmdb_id] => :environment do |_task, args|
      tmdb_id = args[:tmdb_id].to_i
      abort 'Please provide a TMDB ID: rails import:tmdb:show[12345]' if tmdb_id.zero?

      puts "Importing TV show with TMDB ID: #{tmdb_id}..."

      client = ExternalApis::Tmdb::Client.new
      tmdb_tv = client.tv_details(tmdb_id)

      existing = Work.find_by(tmdb_id: tmdb_id)
      if existing
        puts "Work with TMDB ID #{tmdb_id} already exists: #{existing.title}"
      else
        attributes = ExternalApis::Tmdb::Mapper.tv_to_work(tmdb_tv)
        work = Work.create!(attributes)

        # Import seasons
        (tmdb_tv['seasons'] || []).each do |season_data|
          next if season_data['season_number'].zero?

          season_attrs = ExternalApis::Tmdb::Mapper.tv_season_to_season(season_data)
          work.seasons.create!(season_attrs)
        end

        puts "Imported: #{work.title} with #{work.seasons.count} season(s)"
      end
    rescue ExternalApis::Tmdb::TmdbError => e
      puts "Error: #{e.message}"
    end

    desc 'Full initial import for preprod/prod (movies + TV + anime)'
    task :full_import, [:movie_pages, :tv_pages, :anime_pages] => :environment do |_task, args|
      movie_pages = args[:movie_pages] ? args[:movie_pages].to_i : :all
      tv_pages = args[:tv_pages] ? args[:tv_pages].to_i : :all
      anime_pages = args[:anime_pages] ? args[:anime_pages].to_i : :all

      puts '=== Starting Full TMDB Import ==='
      puts "Movies: #{movie_pages} pages, TV: #{tv_pages} pages, Anime: #{anime_pages} pages"
      puts "This may take a while...\n\n"

      # Import movies
      puts '>>> Importing Movies...'
      movie_results = WorkImporter.call(
        source: :tmdb,
        media_type: :movies,
        pages: movie_pages,
        update_existing: true
      )
      print_results(movie_results)

      # Import TV shows
      puts "\n>>> Importing TV Shows..."
      tv_results = WorkImporter.call(
        source: :tmdb,
        media_type: :tv,
        pages: tv_pages,
        import_seasons: true,
        update_existing: true
      )
      print_results(tv_results)

      # Import anime
      puts "\n>>> Importing Anime..."
      anime_results = WorkImporter.call(
        source: :tmdb,
        media_type: :tv,
        pages: anime_pages,
        work_type: 'anime',
        with_genres: '16',
        import_seasons: true,
        update_existing: true
      )
      print_results(anime_results)

      puts "\n=== Full Import Complete ==="
      total_imported = movie_results[:imported] + tv_results[:imported] + anime_results[:imported]
      total_updated = movie_results[:updated] + tv_results[:updated] + anime_results[:updated]
      puts "Total imported: #{total_imported}"
      puts "Total updated: #{total_updated}"
    end

    desc 'Trigger the weekly TMDB sync job manually'
    task :sync, [:full] => :environment do |_task, args|
      full_sync = args[:full] == 'true'

      puts "Enqueueing TmdbSyncJob (full_sync: #{full_sync})..."
      TmdbSyncJob.perform_later(media_type: :all, full_sync: full_sync)
      puts 'Job enqueued! Check Sidekiq for progress.'
    end

    desc 'Run the weekly TMDB sync job synchronously (for testing)'
    task :sync_now, [:full] => :environment do |_task, args|
      full_sync = args[:full] == 'true'

      puts "Running TmdbSyncJob synchronously (full_sync: #{full_sync})..."
      TmdbSyncJob.new.perform(media_type: :all, full_sync: full_sync)
      puts 'Done!'
    end
  end

  def print_results(results)
    puts "\n=== Import Complete ==="
    puts "Imported: #{results[:imported]}"
    puts "Updated: #{results[:updated]}"
    puts "Skipped: #{results[:skipped]}"
    puts "Errors: #{results[:errors].count}"

    return if results[:errors].empty?

    puts "\nErrors:"
    results[:errors].each do |error|
      puts "  - #{error[:title]}: #{error[:error]}"
    end
  end

  def fetch_tmdb_data(client, work)
    case work.work_type
    when 'movie'
      client.movie_details(work.tmdb_id)
    when 'serie', 'anime'
      client.tv_details(work.tmdb_id)
    end
  rescue ExternalApis::Tmdb::TmdbError
    nil
  end

  def map_tmdb_data(tmdb_data, work)
    case work.work_type
    when 'movie'
      ExternalApis::Tmdb::Mapper.movie_to_work(tmdb_data)
    when 'serie', 'anime'
      ExternalApis::Tmdb::Mapper.tv_to_work(tmdb_data, work_type: work.work_type)
    end
  end
end
