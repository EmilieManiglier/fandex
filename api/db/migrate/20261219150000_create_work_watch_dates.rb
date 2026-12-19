# frozen_string_literal: true

# Date on which a user watched or read a work. Only the year is required: the month and the day are often unknown.
class CreateWorkWatchDates < ActiveRecord::Migration[8.1]
  def change
    create_table :work_watch_dates do |t|
      # Lookups by user are covered by the unique index below
      t.references :user, null: false, foreign_key: true, index: false
      t.references :work, null: false, foreign_key: true
      t.integer :year, null: false
      t.integer :month
      t.integer :day
      t.timestamps
    end
    add_index :work_watch_dates, [:user_id, :work_id], unique: true
  end
end
