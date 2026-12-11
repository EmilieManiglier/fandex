# frozen_string_literal: true

class AddAnilistFieldsToWorks < ActiveRecord::Migration[8.1]
  def change
    change_table :works, bulk: true do |t|
      t.integer :anilist_id
      t.float :anilist_rating
      t.index :anilist_id, unique: true
    end
  end
end
