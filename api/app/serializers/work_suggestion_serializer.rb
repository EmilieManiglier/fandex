# frozen_string_literal: true

# Lightweight serializer for search suggestions: only what the search dropdown displays
# (no synopsis rendering, no genres) to keep the response small and cheap to build, with the "Vu" / "À voir"
# status of each work for the signed in user.
class WorkSuggestionSerializer < ApplicationSerializer
  identifier :slug

  fields :alternative_titles, :id, :release_date, :release_year, :title, :work_type

  field :poster, &:poster_url

  # Cast or crew member the searched term matched, so that the dropdown explains a match outside the titles
  field :matched_person, default: nil do |work, options|
    options[:query] && work.person_matching(options[:query])
  end

  # Given for the signed in user (see List.status_work_ids_for), null otherwise
  field :watched, default: nil do |work, options|
    WorkSerializer.in_status_list?(work, options, List::WATCHED_SLUG)
  end

  field :to_watch, default: nil do |work, options|
    WorkSerializer.in_status_list?(work, options, List::TO_WATCH_SLUG)
  end
end
