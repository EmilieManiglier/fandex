# frozen_string_literal: true

class AddTmdbRatingAndCreateWorkRatings < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :tmdb_rating, :float

    reversible do |dir|
      dir.up do
        update 'UPDATE works SET tmdb_rating = global_rating'
      end
    end

    create_table :work_ratings do |t|
      t.float :score, null: false
      t.references :user, null: false, foreign_key: true
      t.references :work, null: false, foreign_key: true

      t.timestamps
    end

    add_index :work_ratings, [:user_id, :work_id], unique: true
  end
end
