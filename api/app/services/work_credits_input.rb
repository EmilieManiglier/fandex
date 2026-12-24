# frozen_string_literal: true

# Cast, crew and keywords sent by the admin form, as a JSON string (multipart form) or an array (JSON body).
# Entries keep the keys stored by the syncs only, so that an unchanged list is not seen as edited.
module WorkCreditsInput
  CAST_KEYS = ['id', 'name', 'original_name', 'character', 'photo'].freeze
  CREW_KEYS = ['id', 'anilist_id', 'name', 'original_name', 'job'].freeze
  CREW_JOBS = ['director', 'creator', 'author', 'artist'].freeze
  # Left out when empty: TMDB people have no AniList id and the other way round, manual ones have neither
  ID_KEYS = ['id', 'anilist_id'].freeze

  module_function

  # @return [Array<Hash>, nil] Nil when not sent or not readable: the cast is then left as is
  def cast(value)
    entries(value)&.filter_map { |entry| clean(entry, CAST_KEYS) }
  end

  def crew(value)
    entries(value)&.filter_map { |entry| clean(entry, CREW_KEYS) }
                  &.select { |entry| CREW_JOBS.include?(entry['job']) }
  end

  # @return [Array<String>, nil] Stripped, unique and without blanks, nil when not sent or not readable
  def keywords(value)
    parse_list(value)&.filter_map { |keyword| text(keyword) }&.uniq
  end

  def entries(value)
    parse_list(value)&.map { |entry| entry.respond_to?(:to_unsafe_h) ? entry.to_unsafe_h : entry }&.grep(Hash)
  end

  # A JSON string (multipart form) or an array (JSON body), nil otherwise
  def parse_list(value)
    list = value.is_a?(String) ? JSON.parse(value) : value
    list if list.is_a?(Array)
  rescue JSON::ParserError
    nil
  end

  # Nil for an entry without name
  def clean(entry, keys)
    entry = entry.stringify_keys
    cleaned = keys.index_with do |key|
      ID_KEYS.include?(key) ? Integer(entry[key], exception: false) : text(entry[key])
    end
    return nil if cleaned['name'].blank?

    # Shown as an image by the browsers: only web URLs are kept
    cleaned['photo'] = nil if cleaned.key?('photo') && !cleaned['photo'].to_s.match?(%r{\Ahttps?://})
    cleaned.reject { |key, value| ID_KEYS.include?(key) && value.nil? }
  end

  def text(value)
    value.to_s.strip.presence
  end

  private_class_method :entries, :parse_list, :clean, :text
end
