# frozen_string_literal: true

# Precomputes normalized (lowercased, unaccented) search columns on works and indexes them with pg_trgm,
# so that searching no longer strips HTML / accents on every row at query time.
#
# Runs outside a transaction (concurrent index), so every step is idempotent: if the backfill fails midway,
# running the migration again resumes it instead of failing on existing columns.
class AddSearchColumnsToWorks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    enable_extension 'pg_trgm'

    # Separate statements: change_table(bulk: true) does not support if_not_exists
    # rubocop:disable Rails/BulkChangeTable
    add_column :works, :search_title, :text, if_not_exists: true
    add_column :works, :search_alternative_titles, :text, if_not_exists: true
    add_column :works, :search_document, :text, if_not_exists: true
    # rubocop:enable Rails/BulkChangeTable

    # Only processes works without search columns: resumable.
    # WorkSearchColumns writes every current search column: when a later migration adds one (e.g. search_slug),
    # this one cannot write it yet and that later migration runs the backfill instead.
    if WorkSearchColumns::COLUMNS.all? { |column| column_exists?(:works, column) }
      say_with_time('Backfilling works search columns') { WorkSearchColumns.refresh_all(only_missing: true) }
    end

    add_index :works, :search_document, using: :gin, opclass: :gin_trgm_ops,
                                        algorithm: :concurrently, if_not_exists: true
  end

  def down
    remove_index :works, :search_document, algorithm: :concurrently, if_exists: true
    # rubocop:disable Rails/BulkChangeTable
    remove_column :works, :search_document, if_exists: true
    remove_column :works, :search_alternative_titles, if_exists: true
    remove_column :works, :search_title, if_exists: true
    # rubocop:enable Rails/BulkChangeTable

    disable_extension 'pg_trgm'
  end
end
