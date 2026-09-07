# frozen_string_literal: true

class CreateWorkDuplicates < ActiveRecord::Migration[8.1]
  def change
    create_table :work_duplicates do |t|
      t.references :work, null: false, foreign_key: true
      t.references :duplicate_work, null: false, foreign_key: { to_table: :works }
      t.string :status, null: false, default: 'pending'
      t.string :reason, null: false, default: 'title_similarity'

      t.timestamps
    end

    add_index :work_duplicates, [:work_id, :duplicate_work_id], unique: true
    add_index :work_duplicates, :status
  end
end
