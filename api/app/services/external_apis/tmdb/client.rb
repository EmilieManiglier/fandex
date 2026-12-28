# frozen_string_literal: true

module ExternalApis
  module Tmdb
    # HTTP client for TMDB API
    # Documentation: https://developer.themoviedb.org/reference/intro/getting-started
    class Client
      BASE_URL = 'https://api.themoviedb.org/3/'
      IMAGE_BASE_URL = 'https://image.tmdb.org/t/p'
      # Keywords of pornographic works, which TMDB rarely flags as adult. Broader ones (erotic, erotica, erotic
      # romance, sexploitation, ecchi, nudity) are left out: they also tag mainstream works (Mushoku Tensei,
      # L'Amant, Tampopo)
      SEXUAL_CONTENT_KEYWORDS = {
        155_477 => 'softcore',
        382_870 => 'gay softcore',
        390_308 => 'softcore psychosexual',
        381_597 => 'pinku eiga',
        374_679 => 'gay pinku',
        198_385 => 'hentai',
        384_581 => 'hentai adaptation',
        155_139 => 'porn parody'
      }.freeze
      # Pipe separated: matches the works having any of these keywords
      SEXUAL_CONTENT_KEYWORD_IDS = SEXUAL_CONTENT_KEYWORDS.keys.join('|').freeze

      def initialize
        @connection = build_connection
      end

      # Discover movies with optional filters
      # @param page [Integer] Page number (default: 1)
      # @param options [Hash] Additional filters (sort_by, year, etc.)
      # @return [Hash] API response with results and pagination info
      def discover_movies(page: 1, **)
        get('discover/movie', { page: page, language: 'fr-FR', ** })
      end

      # Discover TV shows with optional filters
      # @param page [Integer] Page number (default: 1)
      # @param options [Hash] Additional filters (sort_by, first_air_date_year, etc.)
      # @return [Hash] API response with results and pagination info
      def discover_tv(page: 1, **)
        get('discover/tv', { page: page, language: 'fr-FR', ** })
      end

      # Get movie details by TMDB ID
      # @param tmdb_id [Integer] TMDB movie ID
      # @return [Hash] Movie details
      def movie_details(tmdb_id)
        get("movie/#{tmdb_id}", { language: 'fr-FR' })
      end

      # Get TV show details by TMDB ID
      # @param tmdb_id [Integer] TMDB TV show ID
      # @param append_to_response [String, nil] Other data returned by the same request, e.g. 'alternative_titles'
      # @return [Hash] TV show details
      def tv_details(tmdb_id, append_to_response: nil)
        get("tv/#{tmdb_id}", { language: 'fr-FR', append_to_response: append_to_response }.compact)
      end

      # Get the alternative titles of a movie or TV show, by country
      # @param type [Symbol] :movie or :tv
      # @param tmdb_id [Integer] TMDB movie or TV show ID
      # @return [Hash] Titles under 'titles' (movie) or 'results' (TV show)
      def alternative_titles(type, tmdb_id)
        get("#{type}/#{tmdb_id}/alternative_titles")
      end

      # Get the details of a movie or TV show with its credits and keywords, in a single request. TV shows get
      # their credits aggregated over all their episodes, the cast of the latest season only otherwise.
      # @param type [Symbol] :movie or :tv
      # @param tmdb_id [Integer] TMDB movie or TV show ID
      # @param language [String] Language of the names: without French translation, a name stays in its original
      #   script, whereas TMDB knows the English (romanized) name of most people
      # @return [Hash] Details, with 'credits' (movie) or 'aggregate_credits' (TV show) and 'keywords'
      def details_with_credits(type, tmdb_id, language: 'fr-FR')
        credits = type == :movie ? 'credits' : 'aggregate_credits'
        get("#{type}/#{tmdb_id}", { language: language, append_to_response: "#{credits},keywords" })
      end

      # Get the English title of a movie or TV show (its original title when it has no English translation)
      # @param type [Symbol] :movie or :tv
      # @param tmdb_id [Integer] TMDB movie or TV show ID
      # @return [String, nil] English title
      def english_title(type, tmdb_id)
        get("#{type}/#{tmdb_id}", { language: 'en-US' })[type == :movie ? 'title' : 'name']
      end

      # Get the official TMDB genres of a kind, named in French
      # @param type [Symbol] :movie or :tv
      # @return [Array<Hash>] Genres with their id and name
      def genres(type)
        get("genre/#{type}/list", { language: 'fr-FR' })['genres']
      end

      # Get TV season details
      # @param tv_id [Integer] TMDB TV show ID
      # @param season_number [Integer] Season number
      # @return [Hash] Season details
      def tv_season_details(tv_id, season_number)
        get("tv/#{tv_id}/season/#{season_number}", { language: 'fr-FR' })
      end

      # Search for movies
      # @param query [String] Search query
      # @param page [Integer] Page number
      # @return [Hash] Search results
      def search_movies(query, page: 1)
        get('search/movie', { query: query, page: page, language: 'fr-FR' })
      end

      # Search for TV shows
      # @param query [String] Search query
      # @param page [Integer] Page number
      # @return [Hash] Search results
      def search_tv(query, page: 1)
        get('search/tv', { query: query, page: page, language: 'fr-FR' })
      end

      # Build full image URL from TMDB path
      # @param path [String] Image path from TMDB (e.g., "/abc123.jpg")
      # @param size [String] Image size (w500, original, etc.)
      # @return [String, nil] Full image URL or nil if path is blank
      def self.image_url(path, size: 'w500')
        return nil if path.blank?

        "#{IMAGE_BASE_URL}/#{size}#{path}"
      end

      private

      def build_connection
        Faraday.new(url: BASE_URL) do |conn|
          conn.request :json
          conn.response :json, content_type: /\bjson$/
          conn.request :retry, {
            max: 3,
            interval: 0.5,
            interval_randomness: 0.5,
            backoff_factor: 2,
            exceptions: [Faraday::TimeoutError, Faraday::ConnectionFailed]
          }
          conn.headers['Authorization'] = "Bearer #{api_token}"
          conn.headers['Accept'] = 'application/json'
        end
      end

      def api_token
        ENV.fetch('TMDB_API_TOKEN') do
          raise TmdbError, 'TMDB_API_TOKEN environment variable is not set'
        end
      end

      def get(path, params = {})
        response = @connection.get(path, params)
        handle_response(response)
      end

      def handle_response(response)
        case response.status
        when 200..299
          response.body
        when 401
          raise TmdbError, 'Invalid API token'
        when 404
          raise TmdbNotFoundError, 'Resource not found'
        when 429
          raise TmdbError, 'Rate limit exceeded'
        else
          raise TmdbError, "TMDB API error: #{response.status} - #{response.body}"
        end
      end
    end
  end
end
