# frozen_string_literal: true

# Lightweight serializer for search suggestions: only what the search dropdown displays
# (no synopsis rendering, no genres) to keep the response small and cheap to build.
class WorkSuggestionSerializer < ApplicationSerializer
  identifier :slug

  fields :alternative_titles, :id, :release_date, :release_year, :title, :work_type

  field :poster, &:poster_url
end
