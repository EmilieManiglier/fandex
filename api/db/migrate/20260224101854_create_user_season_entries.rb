# frozen_string_literal: true

class CreateUserSeasonEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :user_season_entries do |t|
      t.string :status, null: false, default: 'to_watch'
      t.datetime :watched_at

      t.references :user, null: false, foreign_key: true
      t.references :season, null: false, foreign_key: true
      t.references :list, null: false, foreign_key: true

      t.timestamps
    end

    # A user can only have one entry per season per list
    add_index :user_season_entries, [:user_id, :season_id, :list_id], unique: true
  end
end
