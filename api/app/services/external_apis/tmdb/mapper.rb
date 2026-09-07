# frozen_string_literal: true

module ExternalApis
  module Tmdb
    # Maps TMDB API responses to Work model attributes
    # This allows normalizing external data to our internal format
    class Mapper
      # Map a TMDB movie response to Work attributes
      # @param tmdb_movie [Hash] Raw TMDB movie data
      # @return [Hash] Attributes ready for Work.create/update
      # Note: tmdb_collection is only present in detailed responses, not discover
      def self.movie_to_work(tmdb_movie)
        {
          title: tmdb_movie['title'],
          alternative_titles: extract_alternative_titles(tmdb_movie, :movie),
          synopsis: tmdb_movie['overview'],
          poster: Client.image_url(tmdb_movie['poster_path']),
          banner: Client.image_url(tmdb_movie['backdrop_path'], size: 'original'),
          work_type: 'movie',
          status: movie_status(tmdb_movie),
          source: 'tmdb',
          release_date: parse_date(tmdb_movie['release_date']),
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
      # @return [Hash] Attributes ready for Work.create/update
      def self.tv_to_work(tmdb_tv, work_type: 'serie')
        {
          title: tmdb_tv['name'],
          alternative_titles: extract_alternative_titles(tmdb_tv, :tv),
          synopsis: tmdb_tv['overview'],
          poster: Client.image_url(tmdb_tv['poster_path']),
          banner: Client.image_url(tmdb_tv['backdrop_path'], size: 'original'),
          work_type: determine_work_type(tmdb_tv, work_type),
          status: tv_status(tmdb_tv),
          source: 'tmdb',
          release_date: parse_date(tmdb_tv['first_air_date']),
          tmdb_id: tmdb_tv['id'],
          tmdb_genre_ids: extract_genre_ids(tmdb_tv),
          tmdb_rating: tmdb_tv['vote_average']&.positive? ? tmdb_tv['vote_average'].round(1) : nil,
          global_rating: tmdb_tv['vote_average']&.positive? ? tmdb_tv['vote_average'].round(1) : nil,
          original_language: tmdb_tv['original_language'] || nil
        }
      end

      # Map TMDB TV season to Season attributes
      # @param tmdb_season [Hash] Raw TMDB season data
      # @return [Hash] Attributes ready for Season.create/update
      def self.tv_season_to_season(tmdb_season)
        {
          number: tmdb_season['season_number'],
          title: tmdb_season['name'],
          synopsis: tmdb_season['overview'],
          poster: Client.image_url(tmdb_season['poster_path']),
          episode_count: tmdb_season['episode_count'],
          aired_at: parse_date(tmdb_season['air_date']),
          is_default: tmdb_season['season_number'] == 1
        }
      end

      class << self
        private

        def extract_alternative_titles(data, type)
          titles = []

          # Add original title if different from localized title
          original_key = type == :movie ? 'original_title' : 'original_name'
          localized_key = type == :movie ? 'title' : 'name'

          titles << data[original_key] if data[original_key].present? && data[original_key] != data[localized_key]

          titles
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
