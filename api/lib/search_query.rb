# frozen_string_literal: true

# A search term truncated, normalized and escaped once, then shared by the search scopes.
class SearchQuery
  # Longer terms are truncated: no title needs more, and it bounds normalization and LIKE costs
  MAX_LENGTH = 100
  # pg_trgm indexes trigrams: shorter terms cannot use the trigram index efficiently
  TRIGRAM_MIN_LENGTH = 3
  # Only these columns are interpolated in the SQL of #all_words_condition
  SEARCH_COLUMNS = ['works.search_title', 'works.search_alternative_titles', 'works.search_slug',
                    'works.search_document'].freeze

  attr_reader :normalized

  def self.wrap(term)
    term.is_a?(self) ? term : new(term)
  end

  def initialize(term)
    @normalized = SearchNormalizer.normalize(term.to_s.strip.first(MAX_LENGTH))
  end

  delegate :blank?, :present?, :length, to: :normalized

  def short?
    length < TRIGRAM_MIN_LENGTH
  end

  def prefix_pattern
    "#{escaped}%"
  end

  def contains_pattern
    "%#{escaped}%"
  end

  # Words of the term, matched in any order (e.g. "spy family" finds "Spy x Family")
  def words
    @words ||= normalized.split.uniq
  end

  # Words long enough to use the trigram index
  def indexed_words
    words.select { |word| word.length >= TRIGRAM_MIN_LENGTH }
  end

  # SQL condition matching a column holding all the given words (every word by default), in any order
  def all_words_condition(column, only: words)
    raise ArgumentError, "Unknown search column: #{column}" unless SEARCH_COLUMNS.include?(column)
    return 'FALSE' if only.empty?

    only.map { |word| ActiveRecord::Base.sanitize_sql_array(["#{column} LIKE ?", like_pattern(word)]) }
        .join(' AND ')
  end

  private

  def escaped
    @escaped ||= ActiveRecord::Base.sanitize_sql_like(normalized)
  end

  def like_pattern(word)
    "%#{ActiveRecord::Base.sanitize_sql_like(word)}%"
  end
end
