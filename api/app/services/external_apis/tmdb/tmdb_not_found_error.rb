# frozen_string_literal: true

module ExternalApis
  module Tmdb
    # Raised when TMDB no longer knows the requested work: asking again will not help.
    # In its own file so that Zeitwerk finds it, like any constant (e.g. in a rake task, without eager loading).
    class TmdbNotFoundError < TmdbError; end
  end
end
