# frozen_string_literal: true

# Number of times a user watched (or read) a work, rewatches included. Kept apart from the watched list so that it
# survives the work leaving the list (e.g. put back in to-watch to be rewatched).
class CreateWorkWatchCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :work_watch_counts do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :work, null: false, foreign_key: true
      t.integer :count, null: false
      t.timestamps
    end

    add_index :work_watch_counts, [:user_id, :work_id], unique: true
  end
end
