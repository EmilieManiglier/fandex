# frozen_string_literal: true

module ExternalApis
  module Tmdb
    # Maps TMDB API responses to Work model attributes
    # This allows normalizing external data to our internal format
    class Mapper
      TITLE_KEYS = { movie: ['title', 'original_title'], tv: ['name', 'original_name'] }.freeze

      # Map a TMDB movie response to Work attributes
      # @param tmdb_movie [Hash] Raw TMDB movie data
      # @param english_title [String, nil] English title, for works without a readable French title
      # @return [Hash] Attributes ready for Work.create/update
      # Note: tmdb_collection is only present in detailed responses, not discover
      def self.movie_to_work(tmdb_movie, english_title: nil)
        release_date = parse_date(tmdb_movie['release_date'])
        title, *alternative_titles = titles(tmdb_movie, :movie, english_title)

        {
          title: title,
          alternative_titles: alternative_titles,
          synopsis: tmdb_movie['overview'],
          poster: Client.image_url(tmdb_movie['poster_path']),
          banner: Client.image_url(tmdb_movie['backdrop_path'], size: 'original'),
          work_type: 'movie',
          status: release_date && release_date > Date.current ? 'upcoming' : movie_status(tmdb_movie),
          source: 'tmdb',
          release_date: release_date,
          tmdb_id: tmdb_movie['id'],
          tmdb_genre_ids: extract_genre_ids(tmdb_movie),
          tmdb_collection: tmdb_movie['belongs_to_collection'],
          tmdb_rating: tmdb_movie['vote_average']&.positive? ? tmdb_movie['vote_average'].round(1) : nil,
          global_rating: tmdb_movie['vote_average']&.positive? ? tmdb_movie['vote_average'].round(1) : nil,
          original_language: tmdb_movie['original_language'] || nil
        }
      end

      # Map a TMDB TV show response to Work attributes
      # @param tmdb_tv [Hash] Raw TMDB TV show data
      # @param work_type [String] 'serie' or 'anime' (based on genre or manual override)
      # @param english_title [String, nil] English title, for works without a readable French title
      # @return [Hash] Attributes ready for Work.create/update
      def self.tv_to_work(tmdb_tv, work_type: 'serie', english_title: nil)
        release_date = parse_date(tmdb_tv['first_air_date'])
        title, *alternative_titles = titles(tmdb_tv, :tv, english_title)

        {
          title: title,
          alternative_titles: alternative_titles,
          synopsis: tmdb_tv['overview'],
          poster: Client.image_url(tmdb_tv['poster_path']),
          banner: Client.image_url(tmdb_tv['backdrop_path'], size: 'original'),
          work_type: determine_work_type(tmdb_tv, work_type),
          status: release_date && release_date > Date.current ? 'upcoming' : tv_status(tmdb_tv),
          source: 'tmdb',
          release_date: release_date,
          tmdb_id: tmdb_tv['id'],
          tmdb_genre_ids: extract_genre_ids(tmdb_tv),
          tmdb_rating: tmdb_tv['vote_average']&.positive? ? tmdb_tv['vote_average'].round(1) : nil,
          global_rating: tmdb_tv['vote_average']&.positive? ? tmdb_tv['vote_average'].round(1) : nil,
          original_language: tmdb_tv['original_language'] || nil
        }
      end

      # Map TMDB TV season to a child Work's attributes
      # @param tmdb_season [Hash] Raw TMDB season data
      # @return [Hash] Attributes ready for Work.create/update
      def self.tv_season_to_work(tmdb_season, parent_work)
        {
          parent_work_id: parent_work.id,
          season_number: tmdb_season['season_number'],
          title: season_title(parent_work, tmdb_season['season_number']),
          synopsis: tmdb_season['overview'],
          poster: Client.image_url(tmdb_season['poster_path']),
          episode_count: tmdb_season['episode_count'],
          release_date: parse_date(tmdb_season['air_date']),
          work_type: parent_work.work_type,
          status: parent_work.status,
          original_language: parent_work.original_language,
          source: 'tmdb'
        }
      end

      # @param parent_work [Work] Main work of the season
      # @param season_number [Integer]
      def self.season_title(parent_work, season_number)
        "#{parent_work.title} - Saison #{season_number}"
      end

      # Without French translation, TMDB returns the original title as French title: a work whose titles are
      # all in a non-latin script (japanese, korean...) needs its English title to be readable
      # @param data [Hash] TMDB movie or TV show
      # @param type [Symbol] :movie or :tv
      def self.english_title_needed?(data, type)
        titles = data.values_at(*TITLE_KEYS.fetch(type)).compact_blank
        titles.any? && titles.none? { |title| readable_title?(title) }
      end

      # Mostly written in latin script: "鬼滅の刃 柱稽古編 2nd" is not readable by a French audience, "劇場版 ONE PIECE" is
      # @param title [String, nil]
      def self.readable_title?(title)
        letters = title.to_s.scan(/\p{L}/)
        letters.any? && letters.count { |letter| letter.match?(/\p{Latin}/) } * 2 >= letters.size
      end

      # Runtimes are only in the TMDB detail responses, never in the discover ones: they are mapped apart so that
      # a sync from the discover endpoint does not erase them. Each returns minutes, nil when unknown.

      # @param tmdb_movie [Hash] TMDB movie details
      def self.movie_runtime(tmdb_movie)
        positive_minutes(tmdb_movie['runtime'])
      end

      # Average episode runtime of a TV show. TMDB stopped filling episode_run_time for most shows:
      # the runtime of the last (or next) aired episode is used instead.
      # @param tmdb_tv [Hash] TMDB TV show details
      def self.tv_runtime(tmdb_tv)
        average_minutes(tmdb_tv['episode_run_time']) ||
          positive_minutes(tmdb_tv.dig('last_episode_to_air', 'runtime')) ||
          positive_minutes(tmdb_tv.dig('next_episode_to_air', 'runtime'))
      end

      # Average episode runtime of a TV season
      # @param tmdb_season [Hash] TMDB season details, with its episodes
      def self.season_runtime(tmdb_season)
        average_minutes((tmdb_season['episodes'] || []).pluck('runtime'))
      end

      class << self
        private

        def positive_minutes(value)
          value if value.is_a?(Integer) && value.positive?
        end

        def average_minutes(values)
          minutes = Array(values).filter_map { |value| positive_minutes(value) }
          (minutes.sum.to_f / minutes.size).round if minutes.any?
        end

        # The first readable title (French, original then English) comes first, the other ones are alternatives
        def titles(data, type, english_title)
          candidates = [*data.values_at(*TITLE_KEYS.fetch(type)), english_title].compact_blank.uniq
          title = candidates.find { |candidate| readable_title?(candidate) } || candidates.first

          [title, *(candidates - [title])]
        end

        # Extract genre IDs from TMDB response
        # Works with both list responses (genre_ids) and detail responses (genres)
        # @param data [Hash] TMDB response data
        # @return [Array<Integer>] Array of TMDB genre IDs
        def extract_genre_ids(data)
          data['genre_ids'] || data['genres']&.pluck('id') || []
        end

        def movie_status(tmdb_movie)
          case tmdb_movie['status']
          when 'In Production', 'Planned', 'Rumored'
            'ongoing'
          when 'Canceled'
            'cancelled'
          else
            'finished' # Released, Post Production, or unknown
          end
        end

        def tv_status(tmdb_tv)
          case tmdb_tv['status']
          when 'Ended'
            'finished'
          when 'Canceled'
            'cancelled'
          else
            'ongoing' # Returning Series, In Production, Planned, Pilot, or unknown
          end
        end

        def determine_work_type(tmdb_tv, default_type)
          # TMDB genre ID 16 = Animation
          genre_ids = tmdb_tv['genre_ids'] || tmdb_tv['genres']&.pluck('id') || []

          if genre_ids.include?(16) && japanese_origin?(tmdb_tv)
            'anime'
          else
            default_type
          end
        end

        def japanese_origin?(tmdb_tv)
          origin_countries = tmdb_tv['origin_country'] || []
          origin_countries.include?('JP')
        end

        def parse_date(date_string)
          return nil if date_string.blank?

          Date.parse(date_string)
        rescue Date::Error
          nil
        end
      end
    end
  end
end
