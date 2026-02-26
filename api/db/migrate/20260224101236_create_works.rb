# frozen_string_literal: true

class CreateWorks < ActiveRecord::Migration[8.1]
  def change
    create_table :works do |t|
      t.string :title, null: false
      t.string :alternative_titles, array: true, default: []
      t.string :slug, null: false
      t.text :synopsis
      t.string :poster
      t.string :banner
      t.string :work_type, null: false
      t.string :status
      t.date :release_date
      t.string :source
      t.integer :tmdb_id
      t.float :global_rating
      t.string :original_language

      t.references :franchise, null: true, foreign_key: true

      t.timestamps
    end

    add_index :works, :slug, unique: true
    add_index :works, :tmdb_id
    add_index :works, :work_type
  end
end
