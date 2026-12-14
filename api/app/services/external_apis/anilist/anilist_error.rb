# frozen_string_literal: true

module ExternalApis
  module Anilist
    # Raised when the AniList API cannot be reached or rejects a request
    class AnilistError < StandardError; end
  end
end
