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

      # Genre 16 = Animation: only the Japanese ones are animes, the other countries would bring cartoons
      results = WorkImporter.call(
        source: :tmdb,
        media_type: :tv,
        pages: pages,
        work_type: 'anime',
        with_genres: '16',
        with_origin_country: ExternalApis::Tmdb::Mapper::ANIME_ORIGIN_COUNTRY,
        import_seasons: true,
        update_existing: false
      )

      print_results(results)
    end

    desc 'Link the TMDB movies without franchise to the franchise of their TMDB collection'
    task franchises: :environment do
      linked_count = TmdbFranchiseLinkJob.perform_now
      puts "#{linked_count} movie(s) linked to a franchise"
    end

    desc 'Fill the runtimes TMDB was not asked for yet: rails import:tmdb:runtimes[limit] (or TMDB_RUNTIMES_LIMIT)'
    task :runtimes, [:limit] => :environment do |_task, args|
      limit = args[:limit].presence || ENV.fetch('TMDB_RUNTIMES_LIMIT', nil).presence
      abort 'The limit must be a positive integer' if limit && !limit.match?(/\A[1-9]\d*\z/)

      # Shares the lock of the sync: both request TMDB, and new works must be imported before their runtime
      File.open(Rails.root.join('tmp/tmdb-sync.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
        abort 'A TMDB sync is already running' unless lock.flock(File::LOCK_EX | File::LOCK_NB)

        filled_count = TmdbRuntimeSyncJob.perform_now(limit: limit&.to_i)
        puts "#{filled_count} runtime(s) filled"
      end
    end

    desc 'Fill the cast, crew and keywords of the TMDB works: rails import:tmdb:credits[limit] (or TMDB_CREDITS_LIMIT)'
    task :credits, [:limit] => :environment do |_task, args|
      limit = args[:limit].presence || ENV.fetch('TMDB_CREDITS_LIMIT', nil).presence
      abort 'The limit must be a positive integer' if limit && !limit.match?(/\A[1-9]\d*\z/)

      # Shares the lock of the sync: both request TMDB, and new works must be imported before their credits
      File.open(Rails.root.join('tmp/tmdb-sync.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
        abort 'A TMDB sync is already running' unless lock.flock(File::LOCK_EX | File::LOCK_NB)

        synced_count = TmdbCreditsSyncJob.perform_now(limit: limit&.to_i)
        puts "#{synced_count} work(s) given their credits"
      end
    end

    desc 'Give their English title (and a readable slug) to the works imported under a non-latin title'
    task english_titles: :environment do
      puts "#{TmdbEnglishTitleBackfill.call} work(s) renamed"
    end

    desc 'Add their romaji titles (e.g. "Mahoutsukai Reimeiki") to the Japanese TMDB works'
    task romaji_titles: :environment do
      puts "#{TmdbRomajiTitlesBackfill.call} work(s) given romaji titles"
    end

    desc 'Create the TMDB genres and give their genres to the TMDB works without any'
    task genres: :environment do
      results = TmdbGenreBackfill.call
      puts "#{results[:genres]} genre(s) created or linked to TMDB, #{results[:works]} work(s) given their genres"
    end

    desc 'List the TMDB works with a sexual content keyword: rails import:tmdb:purge_sexual_content[confirm] ' \
         'deletes them'
    task :purge_sexual_content, [:confirm] => :environment do |_task, args|
      dry_run = args[:confirm] != 'confirm'
      works = TmdbSexualContentPurge.call(dry_run: dry_run)

      works.each { |work| puts "- #{work.title} (#{work.work_type}, TMDB #{work.tmdb_id})" }
      puts "#{works.size} work(s) #{dry_run ? 'to delete, run again with [confirm] to delete them' : 'deleted'}"
    end

    desc 'List the TV shows overwritten by the TMDB movie sharing their id: ' \
         'rails import:tmdb:repair_overwritten_shows[confirm] repairs them from TMDB'
    task :repair_overwritten_shows, [:confirm] => :environment do |_task, args|
      dry_run = args[:confirm] != 'confirm'
      shows = TmdbOverwrittenShowsRepair.call(dry_run: dry_run)

      shows.each do |show|
        franchise = show.franchise ? ", franchise #{show.franchise.name} to check" : ''
        puts "- #{show.title} (TMDB #{show.tmdb_id}, seasons: #{show.seasons.map(&:title).join(', ')}#{franchise})"
      end
      puts "#{shows.size} show(s) #{dry_run ? 'to repair, run again with [confirm] to repair them' : 'repaired'}"
    end

    desc 'Import the movies and TV shows released recently or about to be: rails import:tmdb:releases[pages]'
    task :releases, [:pages] => :environment do |_task, args|
      pages = (args[:pages] || ENV.fetch('TMDB_RELEASES_PAGES', TmdbReleasesSyncJob::PAGES)).to_i
      unless pages.between?(1, WorkImporter::MAX_TMDB_PAGES)
        abort "Pages must be between 1 and #{WorkImporter::MAX_TMDB_PAGES}"
      end

      TmdbReleasesSyncJob.perform_now(pages: pages).each do |kind, results|
        puts "#{kind}: #{results[:imported]} imported, #{results[:updated]} updated"
      end
    end

    desc 'Refresh the listed works whose release may still change: rails import:tmdb:refresh_listed[limit]'
    task :refresh_listed, [:limit] => :environment do |_task, args|
      limit = args[:limit].presence&.to_i
      results = TmdbListedWorksRefreshJob.perform_now(limit: limit)

      puts "#{results[:refreshed]} work(s) refreshed, #{results[:failed]} failed"
    end

    desc 'Import the seasons of the TMDB TV shows without any (e.g. created from the admin)'
    task missing_seasons: :environment do
      puts "#{TmdbMissingSeasonsImport.call} show(s) got their seasons"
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

      if Work.with_tmdb_id(tmdb_id, :movie).exists?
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

      existing = Work.with_tmdb_id(tmdb_id, :tv).first
      if existing
        puts "Work with TMDB ID #{tmdb_id} already exists: #{existing.title}"
      else
        attributes = ExternalApis::Tmdb::Mapper.tv_to_work(tmdb_tv)
        work = Work.create!(attributes)

        # Import seasons
        (tmdb_tv['seasons'] || []).each do |season_data|
          next if season_data['season_number'].zero?

          season_attrs = ExternalApis::Tmdb::Mapper.tv_season_to_work(season_data, work)
          Work.create!(season_attrs)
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
        with_origin_country: ExternalApis::Tmdb::Mapper::ANIME_ORIGIN_COUNTRY,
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
      Rake::Task['import:tmdb:sync_now'].invoke(args[:full])
    end

    desc 'Run TMDB sync synchronously with TMDB_SYNC_* options'
    task :sync_now, [:full] => :environment do |_task, args|
      full = args[:full].presence || ENV.fetch('TMDB_SYNC_FULL', 'false')
      abort 'TMDB_SYNC_FULL must be true or false' unless ['true', 'false'].include?(full)

      full_sync = full == 'true'
      media_types = ENV.fetch('TMDB_SYNC_MEDIA_TYPES', 'movie,serie,anime').split(',').map(&:strip).uniq
      types = { 'movie' => :movies, 'serie' => :series, 'anime' => :anime }
      abort 'Invalid TMDB_SYNC_MEDIA_TYPES' if media_types.empty? || (media_types - types.keys).any?

      pages = ENV.fetch('TMDB_SYNC_PAGES', full_sync ? WorkImporter::MAX_TMDB_PAGES.to_s : '5')
      page_start = ENV.fetch('TMDB_SYNC_PAGE_START', '1')
      [pages, page_start].each do |value|
        unless value.match?(/\A[1-9]\d*\z/) && value.to_i <= WorkImporter::MAX_TMDB_PAGES
          abort "Pages must be between 1 and #{WorkImporter::MAX_TMDB_PAGES}"
        end
      end
      abort 'TMDB_SYNC_PAGE_START must not exceed TMDB_SYNC_PAGES' if page_start.to_i > pages.to_i
      abort 'Resuming requires TMDB_SYNC_FULL=true' if !full_sync && page_start != '1'

      minimum_release_date = ENV.fetch('TMDB_SYNC_MINIMUM_RELEASE_DATE', TmdbSyncJob::MINIMUM_RELEASE_DATE)
      begin
        valid_date = Date.iso8601(minimum_release_date).iso8601 == minimum_release_date
      rescue Date::Error
        valid_date = false
      end
      abort 'Invalid TMDB_SYNC_MINIMUM_RELEASE_DATE (expected YYYY-MM-DD)' unless valid_date

      File.open(Rails.root.join('tmp/tmdb-sync.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
        abort 'Another TMDB sync is already running' unless lock.flock(File::LOCK_EX | File::LOCK_NB)

        # A failing type (import errors, TMDB unavailable) must not keep the following ones out: the failures are
        # raised once every type is done
        failures = media_types.filter_map do |media_type|
          TmdbSyncJob.perform_now(media_type: types.fetch(media_type), full_sync: full_sync, pages: pages.to_i,
                                  page_start: page_start.to_i, max_pages: full_sync ? pages.to_i : nil,
                                  minimum_release_date: minimum_release_date)
          nil
        rescue StandardError => e
          # Reported on its own: the final error only carries the messages, not the class and backtrace
          Sentry.capture_exception(e)
          warn "#{media_type} import failed: #{e.message}"
          # The import errors already name their type
          e.is_a?(TmdbSyncJob::ImportError) ? e.message : "#{media_type}: #{e.message}"
        end
        raise TmdbSyncJob::ImportError, failures.join(' / ') if failures.any?
      end
      puts 'Done!'
    end
  end

  desc 'Exclude external works from the imports, e.g. works deleted before the exclusion list existed: ' \
       'rails "import:exclude[tmdb_movie,123 456]" (source: tmdb_movie, tmdb_tv or anilist)'
  task :exclude, [:source, :external_ids] => :environment do |_task, args|
    sources = ExcludedWork.sources.keys
    abort "Source must be one of #{sources.join(', ')}" unless sources.include?(args[:source])

    external_ids = args[:external_ids].to_s.split.map { |id| Integer(id, 10, exception: false) }
    if external_ids.empty? || external_ids.any? { |id| id.nil? || id <= 0 }
      abort 'Ids must be positive integers separated by spaces'
    end

    cataloged_ids = ExcludedWork.cataloged_external_ids(args[:source], external_ids)
    abort "Still in the catalog, delete these works instead: #{cataloged_ids.join(', ')}" if cataloged_ids.any?

    external_ids.each { |id| ExcludedWork.find_or_create_by!(source: args[:source], external_id: id) }
    puts "#{external_ids.size} #{args[:source]} work(s) excluded from the imports"
  end

  namespace :anilist do
    desc 'Run AniList sync synchronously with ANILIST_SYNC_* options'
    task sync_now: :environment do
      work_types = ENV.fetch('ANILIST_SYNC_WORK_TYPES', 'manga,manhwa').split(',').map(&:strip).uniq
      allowed_types = AnilistSyncJob::WORK_TYPES.map(&:to_s)
      abort 'Invalid ANILIST_SYNC_WORK_TYPES' if work_types.empty? || (work_types - allowed_types).any?

      pages = ENV.fetch('ANILIST_SYNC_PAGES', AnilistSyncJob::DEFAULT_PAGES.to_s)
      page_start = ENV.fetch('ANILIST_SYNC_PAGE_START', '1')
      # The limit applies to the batch size only: a resumed import can start beyond it (e.g. page 101)
      unless pages.match?(/\A[1-9]\d*\z/) && pages.to_i <= WorkImporter::MAX_ANILIST_PAGES
        abort "ANILIST_SYNC_PAGES must be between 1 and #{WorkImporter::MAX_ANILIST_PAGES}"
      end
      abort 'ANILIST_SYNC_PAGE_START must be a positive integer' unless page_start.match?(/\A[1-9]\d*\z/)

      Rails.root.join('tmp/anilist-sync.lock').open(File::RDWR | File::CREAT, 0o600) do |lock|
        abort 'Another AniList sync is already running' unless lock.flock(File::LOCK_EX | File::LOCK_NB)

        work_types.each do |work_type|
          AnilistSyncJob.perform_now(work_type: work_type.to_sym, pages: pages.to_i, page_start: page_start.to_i)
        end
      end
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
    work.tmdb_type == :movie ? client.movie_details(work.tmdb_id) : client.tv_details(work.tmdb_id)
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
