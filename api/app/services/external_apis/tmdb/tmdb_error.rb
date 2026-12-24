# frozen_string_literal: true

module ExternalApis
  module Tmdb
    # Raised when the TMDB API cannot be reached or rejects a request
    class TmdbError < StandardError; end
  end
end
