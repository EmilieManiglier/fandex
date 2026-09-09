# frozen_string_literal: true

class AddTmdbFieldsToFranchises < ActiveRecord::Migration[8.1]
  def change
    change_table :franchises, bulk: true do |t|
      t.integer :tmdb_id
      t.string :poster
    end

    add_index :franchises, :tmdb_id, unique: true
  end
end
