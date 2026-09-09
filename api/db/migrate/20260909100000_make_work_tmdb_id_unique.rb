# frozen_string_literal: true

class MakeWorkTmdbIdUnique < ActiveRecord::Migration[8.1]
  def change
    remove_index :works, :tmdb_id
    add_index :works, :tmdb_id, unique: true
  end
end
