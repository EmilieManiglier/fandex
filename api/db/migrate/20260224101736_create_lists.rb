# frozen_string_literal: true

class CreateLists < ActiveRecord::Migration[8.1]
  def change
    create_table :lists do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.boolean :is_public, null: false, default: false
      t.boolean :is_auto_list, null: false, default: false

      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    # A user can't have two lists with the same slug
    add_index :lists, [:user_id, :slug], unique: true
  end
end
