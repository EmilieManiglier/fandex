# frozen_string_literal: true

class CreateGenres < ActiveRecord::Migration[8.1]
  def change
    create_table :genres do |t|
      t.string :name, null: false
      t.integer :tmdb_id
      t.string :slug, null: false

      t.timestamps
    end

    add_index :genres, :slug, unique: true
    add_index :genres, :tmdb_id, unique: true
  end
end
