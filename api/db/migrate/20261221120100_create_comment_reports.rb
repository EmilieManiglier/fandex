# frozen_string_literal: true

class CreateCommentReports < ActiveRecord::Migration[8.1]
  def change
    create_table :comment_reports do |t|
      # Deleting an account deletes its comments without callbacks
      t.references :comment, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, null: false, foreign_key: true
      t.string :reason, null: false
      t.text :message
      t.string :status, null: false, default: 'pending'

      t.timestamps
    end

    add_index :comment_reports, [:comment_id, :user_id], unique: true
    add_index :comment_reports, :status
  end
end
