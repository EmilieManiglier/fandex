# frozen_string_literal: true

class CreateSeasons < ActiveRecord::Migration[8.1]
  def change
    create_table :seasons do |t|
      t.integer :number, null: false, default: 1
      t.string :title
      t.text :synopsis
      t.string :poster
      t.date :aired_at
      t.integer :episode_count
      t.boolean :is_default, null: false, default: false

      t.references :work, null: false, foreign_key: true

      t.timestamps
    end

    # A work can't have two seasons with the same number
    add_index :seasons, [:work_id, :number], unique: true
  end
end
