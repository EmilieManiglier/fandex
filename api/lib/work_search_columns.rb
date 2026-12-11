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
  MAX_ATTEMPTS = 3
  COLUMNS = [:search_title, :search_alternative_titles, :search_slug, :search_document].freeze
  # A work needs a refresh as soon as one of its search columns is missing (e.g. written by older code)
  MISSING_COLUMNS_SQL = "(#{COLUMNS.map { |column| "works.#{column} IS NULL" }.join(' OR ')})".freeze

  SYNOPSIS_BODY_SQL = <<~SQL.squish
    SELECT synopses.body FROM action_text_rich_texts synopses
    WHERE synopses.record_type = 'Work' AND synopses.record_id = works.id AND synopses.name = 'synopsis'
  SQL

  # Version of the sources of a work row. Includes the current search_document: a synopsis saved through
  # the model always rewrites it, which also covers an UPDATE re-checked after waiting on a concurrent save.
  WORK_DIGEST_SQL = 'md5(ROW(works.title, works.slug, works.alternative_titles, works.search_slug, ' \
                    'works.search_document)::text)'
  # Version of the synopsis, also catching rich text changes that did not go through the Work model
  SYNOPSIS_DIGEST_SQL = "(SELECT md5(synopses.body) FROM action_text_rich_texts synopses
    WHERE synopses.record_type = 'Work' AND synopses.record_id = works.id AND synopses.name = 'synopsis')".squish

  module_function

  # Every searchable field goes through SearchNormalizer, the slug included: custom slugs may contain accents
  # ("déjà-vu"), and searched terms are always normalized ("deja-vu").
  # Fields are separated by new lines so that a term cannot match across two fields.
  def compute(title:, slug:, alternative_titles:, synopsis:)
    search_title = SearchNormalizer.normalize(title)
    search_alternative_titles = Array(alternative_titles).map { |alt| SearchNormalizer.normalize(alt) }
                                                         .compact_blank.join("\n")
    search_slug = SearchNormalizer.normalize(slug)

    {
      search_title: search_title,
      search_alternative_titles: search_alternative_titles,
      search_slug: search_slug,
      search_document: [search_title, search_alternative_titles, search_slug,
                        SearchNormalizer.normalize(synopsis)].compact_blank.join("\n")
    }
  end

  # Recomputes the search columns in batches (one SELECT and one UPDATE per batch).
  # With only_missing, only works without search columns are processed (idempotent and resumable).
  # Returns the number of updated works.
  #
  # Concurrency: a work may be saved (admin, TMDB import) between the moment a batch is read and the moment
  # it is written. Each row is therefore written only if its sources still match what was read
  # (optimistic check on WORK_DIGEST_SQL and SYNOPSIS_DIGEST_SQL); rows that changed meanwhile are read
  # again and recomputed, up to MAX_ATTEMPTS times. This never overwrites fresher columns with a stale snapshot.
  def refresh_all(only_missing: true, connection: ActiveRecord::Base.connection)
    last_id = 0
    updated = 0

    # Re-reads must hit the database, never the query cache (it would return the stale snapshot again)
    connection.uncached do
      loop do
        rows = fetch_rows(connection, only_missing: only_missing, after_id: last_id)
        break if rows.empty?

        updated += write_with_retry(connection, rows, only_missing)
        last_id = rows.last['id']
      end
    end

    updated
  end

  # Writes the rows, then re-reads and retries the ones modified concurrently.
  # Returns the number of updated works.
  def write_with_retry(connection, rows, only_missing)
    updated = 0

    MAX_ATTEMPTS.times do
      updated_ids = write_rows(connection, rows)
      updated += updated_ids.size

      stale_ids = rows.pluck('id') - updated_ids
      return updated if stale_ids.empty?

      # Rows filled meanwhile by the model callback are no longer "missing": nothing left to do for them
      rows = fetch_rows(connection, only_missing: only_missing, ids: stale_ids)
      return updated if rows.empty?
    end

    Rails.logger.warn(
      "[WorkSearchColumns] Search columns of works #{rows.pluck('id').join(', ')} not refreshed: " \
      "modified concurrently #{MAX_ATTEMPTS} times. Run works:refresh_search_columns again."
    )
    updated
  end

  def fetch_rows(connection, only_missing:, after_id: nil, ids: nil)
    conditions = ['TRUE']
    conditions << ActiveRecord::Base.sanitize_sql_array(['works.id > ?', after_id]) if after_id
    conditions << ActiveRecord::Base.sanitize_sql_array(['works.id IN (?)', ids]) if ids
    conditions << MISSING_COLUMNS_SQL if only_missing

    sql = ActiveRecord::Base.sanitize_sql_array([<<~SQL.squish, BATCH_SIZE])
      SELECT works.id, works.title, works.slug, works.alternative_titles,
             (#{SYNOPSIS_BODY_SQL}) AS synopsis_html,
             #{WORK_DIGEST_SQL} AS work_digest,
             #{SYNOPSIS_DIGEST_SQL} AS synopsis_digest
      FROM works
      WHERE #{conditions.join(' AND ')}
      ORDER BY works.id
      LIMIT ?
    SQL

    # cast_values decodes PostgreSQL arrays (alternative_titles)
    result = connection.select_all(sql)
    result.cast_values.map { |values| result.columns.zip(Array(values)).to_h }
  end

  # Returns the ids of the works actually updated (sources unchanged since they were read)
  def write_rows(connection, rows)
    values = rows.map do |row|
      synopsis = row['synopsis_html'].present? ? ActionText::Content.new(row['synopsis_html']).to_plain_text : nil
      columns = compute(title: row['title'], slug: row['slug'], alternative_titles: row['alternative_titles'],
                        synopsis: synopsis)
      ActiveRecord::Base.sanitize_sql_array(
        ['(?::bigint, ?, ?, ?, ?, ?, ?)', row['id'], *columns.values_at(*COLUMNS), row['work_digest'],
         row['synopsis_digest']]
      )
    end

    # No squish: values contain new lines used as field separators
    connection.exec_query(<<~SQL).rows.flatten # rubocop:disable Rails/SquishedSQLHeredocs
      UPDATE works
      SET search_title = data.search_title,
          search_alternative_titles = data.search_alternative_titles,
          search_slug = data.search_slug,
          search_document = data.search_document
      FROM (VALUES #{values.join(', ')})
        AS data(id, search_title, search_alternative_titles, search_slug, search_document, work_digest,
                synopsis_digest)
      WHERE works.id = data.id
        AND #{WORK_DIGEST_SQL} = data.work_digest
        AND #{SYNOPSIS_DIGEST_SQL} IS NOT DISTINCT FROM data.synopsis_digest
      RETURNING works.id
    SQL
  end

  private_class_method :write_with_retry, :fetch_rows, :write_rows
end
