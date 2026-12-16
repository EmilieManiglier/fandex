# frozen_string_literal: true

# Tracks how far a user is in a work: last episode watched (series, animes) or last chapter read (mangas, manhwas)
class CreateWorkProgresses < ActiveRecord::Migration[8.1]
  def change
    create_table :work_progresses do |t|
      t.references :user, null: false, foreign_key: true
      t.references :work, null: false, foreign_key: true
      t.integer :current_unit, null: false, default: 0
      t.timestamps
    end
    add_index :work_progresses, [:user_id, :work_id], unique: true
  end
end
