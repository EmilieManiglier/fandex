# frozen_string_literal: true

class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      # Deleting an account or a work deletes its notifications without callbacks
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :work, null: false, foreign_key: { on_delete: :cascade }
      t.string :kind, null: false, default: 'release'
      t.date :released_on, null: false
      t.datetime :read_at
      t.datetime :emailed_at

      t.timestamps
    end

    # A user is told once about each release
    add_index :notifications, [:user_id, :work_id, :kind], unique: true
    add_index :notifications, [:user_id, :created_at]
  end
end
