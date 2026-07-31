# frozen_string_literal: true

class CreateListWorks < ActiveRecord::Migration[8.1]
  def change
    create_table :list_works do |t|
      t.references :list, null: false, foreign_key: true
      t.references :work, null: false, foreign_key: true

      t.timestamps
    end

    # A work can only be in a list once
    add_index :list_works, [:list_id, :work_id], unique: true
  end
end
