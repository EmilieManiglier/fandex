# frozen_string_literal: true

# A franchise can gather several external collections (e.g. the TMDB "Lord of the Rings" and "Hobbit" collections):
# the single franchises.tmdb_id column is replaced by a table of external ids.
class CreateFranchiseExternalIds < ActiveRecord::Migration[8.1]
  def up
    create_table :franchise_external_ids do |t|
      t.references :franchise, null: false, foreign_key: true
      t.string :source, null: false
      t.integer :external_id, null: false
      t.timestamps
    end
    add_index :franchise_external_ids, [:source, :external_id], unique: true

    execute <<~SQL.squish
      INSERT INTO franchise_external_ids (franchise_id, source, external_id, created_at, updated_at)
      SELECT id, 'tmdb', tmdb_id, NOW(), NOW() FROM franchises WHERE tmdb_id IS NOT NULL
    SQL

    remove_index :franchises, :tmdb_id
    remove_column :franchises, :tmdb_id
  end

  def down
    add_column :franchises, :tmdb_id, :integer
    add_index :franchises, :tmdb_id, unique: true

    # Only one TMDB collection per franchise can be restored: the oldest one is kept
    execute <<~SQL.squish
      UPDATE franchises SET tmdb_id = external_ids.external_id
      FROM (
        SELECT DISTINCT ON (franchise_id) franchise_id, external_id
        FROM franchise_external_ids WHERE source = 'tmdb' ORDER BY franchise_id, id
      ) AS external_ids
      WHERE franchises.id = external_ids.franchise_id
    SQL

    drop_table :franchise_external_ids
  end
end
