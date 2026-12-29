# frozen_string_literal: true

# Like the facets, the counts ignore the keywords filter itself.
class WorkKeywordOptions
  LIMIT = 20
  MAX_TERM_LENGTH = 100

  def initialize(query, term: nil)
    @query = query
    @term = term.to_s.strip.downcase.first(MAX_TERM_LENGTH)
  end

  # @return [Array<Hash>] value (lowercased keyword), label and count, the selected keywords first
  def call
    rows.map do |value, label, count|
      { value: value, label: label.upcase_first, count: count }
    end
  end

  private

  attr_reader :query, :term

  # The most frequent spelling is displayed ("Music" rather than "music" when most works say so)
  def rows
    Work.from(keywords_of_works, :work_keywords)
        .where(matching_condition)
        .group(Arel.sql('lower(keyword)'))
        .order(*order)
        .limit(LIMIT + query.keywords.size)
        .pluck(Arel.sql('lower(keyword)'), Arel.sql('mode() WITHIN GROUP (ORDER BY keyword)'),
               Arel.sql('COUNT(DISTINCT work_id)'))
  end

  # One row per keyword of each work matching the other filters
  def keywords_of_works
    works = Work.where(id: query.relation(except: [:keywords]).select(:id))
    works.select('works.id AS work_id, unnest(works.keywords) AS keyword')
  end

  # Without a term, every keyword is a candidate. The selected ones are kept even when they do not match
  def matching_condition
    return nil if term.blank?

    matching = Work.sanitize_sql(['lower(keyword) LIKE ?', "%#{Work.sanitize_sql_like(term)}%"])
    query.keywords.empty? ? matching : "#{matching} OR #{selected_condition}"
  end

  def selected_condition
    Work.keywords_condition('keyword', query.keywords)
  end

  def order
    [("#{selected_condition} DESC" if query.keywords.any?), 'COUNT(DISTINCT work_id) DESC', 'lower(keyword)']
      .compact.map { |clause| Arel.sql(clause) }
  end
end
