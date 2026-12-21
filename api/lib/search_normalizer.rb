# frozen_string_literal: true

# Normalizes text for case, accent and punctuation insensitive search: "Pokémon Œuvre" => "pokemon oeuvre",
# "Crazy, Stupid, Love." => "crazy stupid love", "Fast & Furious" => "fast and furious".
# Non-latin scripts (Japanese, Korean...) are kept as is.
# The same normalization must be applied to the stored search columns and to the searched term.
#
# Mirrored by front/app/utils/searchNormalizer.ts (highlights and match hints of the search dropdown):
# any change here must be reported there, then existing rows recomputed (works:refresh_search_columns ALL=1).
module SearchNormalizer
  LIGATURES = { 'œ' => 'oe', 'æ' => 'ae', 'ß' => 'ss', 'ø' => 'o', 'đ' => 'd', 'ł' => 'l' }.freeze
  LIGATURES_REGEX = Regexp.union(LIGATURES.keys)
  ACCENTS_REGEX = /(?<=[\p{Latin}\p{Greek}\p{Cyrillic}])\p{Mn}+/
  # Commas, colons, hyphens, apostrophes... become spaces: titles are found with or without them
  PUNCTUATION_REGEX = /\p{P}/

  module_function

  def normalize(text)
    return '' if text.blank?

    text.to_s
        .unicode_normalize(:nfkd) # Splits accented chars ("é" => "e" + combining accent)
        .gsub(ACCENTS_REGEX, '') # Removes accents of latin, greek and cyrillic letters ("ピ" stays "ピ")
        .unicode_normalize(:nfc) # Recomposes the other scripts (Korean, Japanese...)
        .downcase
        .gsub(LIGATURES_REGEX, LIGATURES)
        .gsub('&', ' and ')
        .gsub(PUNCTUATION_REGEX, ' ')
        .gsub(/\s+/, ' ')
        .strip
  end
end
