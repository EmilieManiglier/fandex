# frozen_string_literal: true

class CreateRatings < ActiveRecord::Migration[8.1]
  def change
    create_table :ratings do |t|
      t.float :score, null: false, default: 0.0

      t.references :user, null: false, foreign_key: true
      t.references :season, null: false, foreign_key: true

      t.timestamps
    end

    # A user can only rate a season once
    add_index :ratings, [:user_id, :season_id], unique: true
  end
end
