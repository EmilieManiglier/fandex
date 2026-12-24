# frozen_string_literal: true

module ExternalApis
  module Tmdb
    # Raised when the TMDB API cannot be reached or rejects a request
    class TmdbError < StandardError; end

    # Raised when TMDB no longer knows the requested work: asking again will not help
    class TmdbNotFoundError < TmdbError; end
  end
end
