# frozen_string_literal: true

class AddAttributesToUser < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.string :username
      t.string :avatar
    end

    add_index :users, :username, unique: true
  end
end
