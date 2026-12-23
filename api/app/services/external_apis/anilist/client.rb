# frozen_string_literal: true

module ExternalApis
  module Anilist
    # HTTP client for the AniList GraphQL API (no API key required)
    # Documentation: https://docs.anilist.co
    class Client
      URL = 'https://graphql.anilist.co'
      PER_PAGE = 50

      MEDIA_FIELDS = <<~GRAPHQL
        id
        title { romaji english native }
        synonyms
        description(asHtml: false)
        status
        startDate { year month day }
        chapters
        countryOfOrigin
        genres
        averageScore
        coverImage { extraLarge large }
        bannerImage
        staff(perPage: 6, sort: [RELEVANCE, ROLE]) { edges { role node { id name { full native } } } }
        tags { name rank isMediaSpoiler isAdult }
      GRAPHQL

      # Pornographic mangas, also excluded by isAdult: the genre is a safety net should AniList stop flagging one
      EXCLUDED_GENRES = ['Hentai'].freeze

      # Variables left out (search, country) are ignored by AniList
      MANGA_PAGE_QUERY = <<~GRAPHQL.freeze
        query ($page: Int, $perPage: Int, $country: CountryCode, $search: String, $sort: [MediaSort]) {
          Page(page: $page, perPage: $perPage) {
            pageInfo { currentPage hasNextPage }
            media(type: MANGA, format: MANGA, countryOfOrigin: $country, search: $search, isAdult: false, genre_not_in: #{EXCLUDED_GENRES.to_json}, sort: $sort) {
              #{MEDIA_FIELDS}
            }
          }
        }
      GRAPHQL

      TIMEOUT = 10
      OPEN_TIMEOUT = 5
      # Caps the wait requested by the Retry-After header of a rate limited response
      MAX_RETRY_INTERVAL = 30

      # @param retries [Integer] Retries of a failed or rate limited request (0 for requests an user is waiting for)
      def initialize(retries: 3)
        @connection = build_connection(retries)
      end

      # Most popular mangas of a country of origin, by descending popularity
      # @param country [String] ISO country code ('JP' for mangas, 'KR' for manhwas)
      # @param page [Integer] Page number (default: 1)
      # @return [Hash] { 'pageInfo' => {...}, 'media' => [...] }
      def popular_manga(country:, page: 1)
        manga_page(page: page, perPage: PER_PAGE, country: country, sort: ['POPULARITY_DESC'])
      end

      # Mangas matching a title, best matches first
      # @param query [String] Searched title (any language, synonyms included)
      # @param country [String, nil] ISO country code ('JP' for mangas, 'KR' for manhwas), nil for every country
      # @param limit [Integer] Maximum number of results
      # @return [Array<Hash>] Raw AniList media
      def search_manga(query, country: nil, limit: 10)
        manga_page(page: 1, perPage: limit, country: country, search: query,
                   sort: ['SEARCH_MATCH', 'POPULARITY_DESC']).fetch('media')
      end

      private

      def build_connection(retries)
        Faraday.new(url: URL) do |conn|
          conn.options.timeout = TIMEOUT
          conn.options.open_timeout = OPEN_TIMEOUT
          conn.request :json
          conn.response :json, content_type: /\bjson$/
          # AniList is rate limited (HTTP 429 with a Retry-After header, honoured by faraday-retry)
          conn.request :retry, {
            max: retries,
            interval: 2,
            backoff_factor: 2,
            max_interval: MAX_RETRY_INTERVAL,
            methods: [:post],
            retry_statuses: [429, 500, 502, 503],
            exceptions: [Faraday::TimeoutError, Faraday::ConnectionFailed, Faraday::RetriableResponse]
          }
          conn.headers['Accept'] = 'application/json'
        end
      end

      # An explicit null filters on null values (no work has a null country): nil variables must be left out
      def manga_page(**variables)
        query(MANGA_PAGE_QUERY, variables.compact).fetch('Page')
      end

      def query(graphql, variables)
        response = @connection.post('', { query: graphql, variables: variables })
        handle_response(response)
      end

      def handle_response(response)
        case response.status
        when 200..299
          errors = response.body['errors']
          raise AnilistError, "AniList API error: #{errors.pluck('message').join(', ')}" if errors.present?

          response.body.fetch('data')
        when 429
          raise AnilistError, 'Rate limit exceeded'
        else
          raise AnilistError, "AniList API error: #{response.status} - #{response.body}"
        end
      end
    end
  end
end
