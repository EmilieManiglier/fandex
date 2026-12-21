# frozen_string_literal: true

class AddSpoilerAndModerationToComments < ActiveRecord::Migration[8.1]
  def change
    change_table :comments, bulk: true do |t|
      t.boolean :spoiler, null: false, default: false
      t.datetime :moderated_at
    end

    add_index :comments, [:work_id, :visibility]
  end
end
