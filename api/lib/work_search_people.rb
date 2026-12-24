# frozen_string_literal: true

# Computes the `search_people` column of works, matched by the catalogue search (see Work.search)
module WorkSearchPeople
  module_function

  # Names of the cast and crew, romanized and original ("hiroki hirano", "平野宏樹"), one per line so that a term
  # cannot match across two people. A two word name is also stored reversed: TMDB writes japanese names in either
  # order ("Kohara Konomi", "Konomi Kohara"). Nil without anyone, the search then skips the work.
  def document(cast_members:, crew_members:)
    names = [*cast_members, *crew_members].flat_map { |person| person.values_at('name', 'original_name') }
    normalized = names.map { |name| SearchNormalizer.normalize(name) }.compact_blank
    reversed = normalized.filter_map { |name| name.split.reverse.join(' ') if name.split.size == 2 }

    (normalized + reversed).uniq.join("\n").presence
  end
end
