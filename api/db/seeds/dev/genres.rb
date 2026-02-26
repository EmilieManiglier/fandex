# frozen_string_literal: true

# TMDB Genre IDs are fixed and documented at:
# https://developer.themoviedb.org/reference/genre-movie-list
# https://developer.themoviedb.org/reference/genre-tv-list
#
# This seed creates all TMDB genres so we can map genre_ids from API responses
# without making additional API calls.

TMDB_GENRES = [
  # Movie genres
  { tmdb_id: 28, name: 'Action' },
  { tmdb_id: 12, name: 'Aventure' },
  { tmdb_id: 16, name: 'Animation' },
  { tmdb_id: 35, name: 'Comédie' },
  { tmdb_id: 80, name: 'Crime' },
  { tmdb_id: 99, name: 'Documentaire' },
  { tmdb_id: 18, name: 'Drame' },
  { tmdb_id: 10751, name: 'Familial' },
  { tmdb_id: 14, name: 'Fantastique' },
  { tmdb_id: 36, name: 'Histoire' },
  { tmdb_id: 27, name: 'Horreur' },
  { tmdb_id: 10402, name: 'Musique' },
  { tmdb_id: 9648, name: 'Mystère' },
  { tmdb_id: 10749, name: 'Romance' },
  { tmdb_id: 878, name: 'Science-Fiction' },
  { tmdb_id: 10770, name: 'Téléfilm' },
  { tmdb_id: 53, name: 'Thriller' },
  { tmdb_id: 10752, name: 'Guerre' },
  { tmdb_id: 37, name: 'Western' },

  # TV-specific genres (some overlap with movies)
  { tmdb_id: 10759, name: 'Action & Adventure' },
  { tmdb_id: 10762, name: 'Kids' },
  { tmdb_id: 10763, name: 'News' },
  { tmdb_id: 10764, name: 'Reality' },
  { tmdb_id: 10765, name: 'Sci-Fi & Fantasy' },
  { tmdb_id: 10766, name: 'Soap' },
  { tmdb_id: 10767, name: 'Talk' },
  { tmdb_id: 10768, name: 'War & Politics' }
].freeze

TMDB_GENRES.each do |genre_data|
  Genre.find_or_create_by(tmdb_id: genre_data[:tmdb_id]) do |genre|
    genre.name = genre_data[:name]
    genre.slug = genre_data[:name].parameterize
  end
end
