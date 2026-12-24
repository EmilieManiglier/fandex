# frozen_string_literal: true

module ExternalApis
  module Anilist
    # Maps AniList API responses to Work model attributes
    class Mapper
      WORK_TYPES = { 'JP' => 'manga', 'KR' => 'manhwa' }.freeze
      LANGUAGES = { 'JP' => 'ja', 'KR' => 'ko' }.freeze

      STATUSES = {
        'FINISHED' => 'finished',
        'RELEASING' => 'ongoing',
        'HIATUS' => 'ongoing',
        'NOT_YET_RELEASED' => 'upcoming',
        'CANCELLED' => 'cancelled'
      }.freeze

      # AniList genres are in English, they are translated to match the existing (French) genres
      GENRE_NAMES = {
        'Action' => 'Action',
        'Adventure' => 'Aventure',
        'Comedy' => 'Comédie',
        'Drama' => 'Drame',
        'Ecchi' => 'Ecchi',
        'Fantasy' => 'Fantastique',
        'Horror' => 'Horreur',
        'Mahou Shoujo' => 'Mahou Shoujo',
        'Mecha' => 'Mecha',
        'Music' => 'Musique',
        'Mystery' => 'Mystère',
        'Psychological' => 'Psychologique',
        'Romance' => 'Romance',
        'Sci-Fi' => 'Science-Fiction',
        'Slice of Life' => 'Tranche de vie',
        'Sports' => 'Sport',
        'Supernatural' => 'Surnaturel',
        'Thriller' => 'Thriller'
      }.freeze

      # Staff roles kept as crew, by job. AniList roles may be detailed, e.g. "Story (Original)" or "Art (Ch. 1-10)"
      CREW_JOBS = { 'Story & Art' => 'author', 'Story' => 'author', 'Original Creator' => 'author',
                    'Art' => 'artist' }.freeze
      MAX_KEYWORDS = 10
      # Relevance of a tag to the manga, in percent: lower ranked tags are too anecdotal to describe it
      MIN_TAG_RANK = 60

      # Map an AniList manga response to Work attributes
      # @param media [Hash] Raw AniList media data
      # @return [Hash] Attributes ready for Work.create/update (genre_names must be extracted before)
      def self.manga_to_work(media)
        title = preferred_title(media)
        start_date = media['startDate'] || {}
        rating = media['averageScore']&.positive? ? (media['averageScore'] / 10.0).round(1) : nil

        {
          title: title,
          alternative_titles: alternative_titles(media, title),
          synopsis: media['description'],
          poster: media.dig('coverImage', 'extraLarge') || media.dig('coverImage', 'large'),
          banner: media['bannerImage'],
          work_type: WORK_TYPES.fetch(media['countryOfOrigin'], 'manga'),
          status: STATUSES.fetch(media['status'], 'ongoing'),
          source: 'anilist',
          release_date: build_date(start_date),
          release_year: build_date(start_date) ? nil : start_date['year'],
          chapter_count: media['chapters'],
          original_language: LANGUAGES[media['countryOfOrigin']],
          anilist_id: media['id'],
          anilist_rating: rating,
          global_rating: rating,
          crew_members: crew_members(media),
          keywords: keywords(media),
          genre_names: (media['genres'] || []).map { |genre| GENRE_NAMES.fetch(genre, genre) }
        }
      end

      class << self
        private

        def crew_members(media)
          media.dig('staff', 'edges').to_a.filter_map do |edge|
            job = CREW_JOBS[edge['role'].to_s.sub(/\s*\(.*\)\z/, '')]
            node = edge['node'] || {}
            name = node.dig('name', 'full')
            next unless job && name.present?

            # anilist_id rather than id: AniList and TMDB number people separately
            { 'anilist_id' => node['id'], 'name' => name, 'original_name' => node.dig('name', 'native'), 'job' => job }
          end.uniq
        end

        # Spoiler and adult tags are left out
        def keywords(media)
          media['tags'].to_a
                       .select { |tag| tag['rank'].to_i >= MIN_TAG_RANK && !tag['isMediaSpoiler'] && !tag['isAdult'] }
                       .sort_by { |tag| -tag['rank'].to_i }
                       .pluck('name').first(MAX_KEYWORDS)
        end

        def preferred_title(media)
          media.dig('title', 'english').presence || media.dig('title', 'romaji').presence ||
            media.dig('title', 'native')
        end

        def alternative_titles(media, title)
          titles = media.fetch('title', {}).values_at('english', 'romaji', 'native')
          (titles + (media['synonyms'] || [])).compact_blank.uniq - [title]
        end

        # AniList dates can be partial (year only, year and month), only full dates are kept
        def build_date(start_date)
          return nil unless start_date.values_at('year', 'month', 'day').all?

          Date.new(start_date['year'], start_date['month'], start_date['day'])
        rescue Date::Error
          nil
        end
      end
    end
  end
end
