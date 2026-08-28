# frozen_string_literal: true

class AddTmdbFieldsToFranchises < ActiveRecord::Migration[8.1]
  def change
    add_column :franchises, :tmdb_id, :integer
    add_column :franchises, :poster, :string
    add_index :franchises, :tmdb_id, unique: true
  end
end
