# frozen_string_literal: true

# A search term truncated, normalized and escaped once, then shared by the search scopes.
class SearchQuery
  # Longer terms are truncated: no title needs more, and it bounds normalization and LIKE costs
  MAX_LENGTH = 100
  # pg_trgm indexes trigrams: shorter terms cannot use the trigram index efficiently
  TRIGRAM_MIN_LENGTH = 3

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

  private

  def escaped
    @escaped ||= ActiveRecord::Base.sanitize_sql_like(normalized)
  end
end
