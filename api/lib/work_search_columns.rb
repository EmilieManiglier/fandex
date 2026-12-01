# frozen_string_literal: true

# Computes and refreshes the normalized search columns of works
# (search_title, search_alternative_titles, search_document).
#
# Used by the Work model callback, the backfill migration and the `works:refresh_search_columns` task.
# Only relies on SQL (no Work model) so that the migration keeps working if the model changes.
#
# Whenever SearchNormalizer or #compute change, existing rows must be recomputed:
#   bin/rails works:refresh_search_columns ALL=1
module WorkSearchColumns
  BATCH_SIZE = 500
  COLUMNS = [:search_title, :search_alternative_titles, :search_document].freeze

  module_function

  # Fields are separated by new lines so that a term cannot match across two fields.
  def compute(title:, slug:, alternative_titles:, synopsis:)
    search_title = SearchNormalizer.normalize(title)
    search_alternative_titles = Array(alternative_titles).map { |alt| SearchNormalizer.normalize(alt) }
                                                         .compact_blank.join("\n")

    {
      search_title: search_title,
      search_alternative_titles: search_alternative_titles,
      search_document: [search_title, search_alternative_titles, slug.to_s.downcase,
                        SearchNormalizer.normalize(synopsis)].compact_blank.join("\n")
    }
  end

  # Recomputes the search columns in batches (one SELECT and one UPDATE per batch).
  # With only_missing, only works without search columns are processed (idempotent and resumable).
  # Returns the number of updated works.
  def refresh_all(only_missing: true, connection: ActiveRecord::Base.connection)
    last_id = 0
    updated = 0

    loop do
      rows = fetch_batch(connection, last_id, only_missing)
      break if rows.empty?

      update_batch(connection, rows)
      updated += rows.size
      last_id = rows.last['id']
    end

    updated
  end

  def fetch_batch(connection, last_id, only_missing)
    sql = ActiveRecord::Base.sanitize_sql_array([<<~SQL.squish, last_id, BATCH_SIZE])
      SELECT works.id, works.title, works.slug, works.alternative_titles, synopses.body AS synopsis_html
      FROM works
      LEFT JOIN action_text_rich_texts synopses
        ON synopses.record_type = 'Work' AND synopses.record_id = works.id AND synopses.name = 'synopsis'
      WHERE works.id > ? #{'AND works.search_document IS NULL' if only_missing}
      ORDER BY works.id
      LIMIT ?
    SQL

    # cast_values decodes PostgreSQL arrays (alternative_titles)
    result = connection.select_all(sql)
    result.cast_values.map { |values| result.columns.zip(Array(values)).to_h }
  end

  def update_batch(connection, rows)
    values = rows.map do |row|
      synopsis = row['synopsis_html'].present? ? ActionText::Content.new(row['synopsis_html']).to_plain_text : nil
      columns = compute(title: row['title'], slug: row['slug'], alternative_titles: row['alternative_titles'],
                        synopsis: synopsis)
      ActiveRecord::Base.sanitize_sql_array(['(?::bigint, ?, ?, ?)', row['id'], *columns.values_at(*COLUMNS)])
    end

    # No squish: values contain new lines used as field separators
    connection.execute(<<~SQL) # rubocop:disable Rails/SquishedSQLHeredocs
      UPDATE works
      SET search_title = data.search_title,
          search_alternative_titles = data.search_alternative_titles,
          search_document = data.search_document
      FROM (VALUES #{values.join(', ')}) AS data(id, search_title, search_alternative_titles, search_document)
      WHERE works.id = data.id
    SQL
  end

  private_class_method :fetch_batch, :update_batch
end
