# frozen_string_literal: true

class CreateReleaseAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :release_alerts do |t|
      # Deleting an account or a work deletes its alerts without callbacks
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :work, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end

    add_index :release_alerts, [:user_id, :work_id], unique: true
  end
end
