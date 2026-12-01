# frozen_string_literal: true

# Precomputes normalized (lowercased, unaccented) search columns on works and indexes them with pg_trgm,
# so that searching no longer strips HTML / accents on every row at query time.
class AddSearchColumnsToWorks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  # Lightweight models so the migration does not depend on the current Work model
  class MigrationRichText < ApplicationRecord
    self.table_name = 'action_text_rich_texts'
  end

  class MigrationWork < ApplicationRecord
    self.table_name = 'works'
  end

  def up
    enable_extension 'pg_trgm'

    change_table :works, bulk: true do |t|
      t.text :search_title
      t.text :search_alternative_titles
      t.text :search_document
    end

    backfill_search_columns

    add_index :works, :search_document, using: :gin, opclass: :gin_trgm_ops, algorithm: :concurrently

    # Search is now accent insensitive through the precomputed columns
    disable_extension 'unaccent'
  end

  def down
    enable_extension 'unaccent'

    remove_index :works, :search_document, algorithm: :concurrently
    change_table :works, bulk: true do |t|
      t.remove :search_title, :search_alternative_titles, :search_document
    end

    disable_extension 'pg_trgm'
  end

  private

  def backfill_search_columns
    MigrationWork.reset_column_information

    MigrationWork.in_batches(of: 500) do |batch|
      synopses = MigrationRichText.where(record_type: 'Work', name: 'synopsis', record_id: batch.select(:id))
                                  .pluck(:record_id, :body).to_h

      rows = batch.pluck(:id, :title, :slug, :alternative_titles).map do |id, title, slug, alternative_titles|
        synopsis = synopses[id].present? ? ActionText::Content.new(synopses[id]).to_plain_text : nil
        columns = Work.search_columns_for(title: title, slug: slug, alternative_titles: alternative_titles,
                                          synopsis: synopsis)
        [id, *columns.values_at(:search_title, :search_alternative_titles, :search_document)]
      end

      update_search_columns(rows)
    end
  end

  # One UPDATE per batch instead of one per work
  def update_search_columns(rows)
    values = rows.map { |row| MigrationWork.sanitize_sql_array(['(?::bigint, ?, ?, ?)', *row]) }.join(', ')

    # No squish: values contain new lines used as field separators
    connection.execute(<<~SQL) # rubocop:disable Rails/SquishedSQLHeredocs
      UPDATE works
      SET search_title = data.search_title,
          search_alternative_titles = data.search_alternative_titles,
          search_document = data.search_document
      FROM (VALUES #{values}) AS data(id, search_title, search_alternative_titles, search_document)
      WHERE works.id = data.id
    SQL
  end
end
