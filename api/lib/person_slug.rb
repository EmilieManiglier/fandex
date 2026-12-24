# frozen_string_literal: true

# Slug of a cast member, in the URL of their page (/personnes/keanu-reeves). Nil for a name without latin letters
# ("平野宏樹"): the page is then reached by the TMDB person id.
# Homonyms share a slug (see PeopleController#person_id_by_slug).
module PersonSlug
  module_function

  def for(name)
    name.to_s.parameterize.presence
  end
end
