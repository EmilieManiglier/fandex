# frozen_string_literal: true

# Matches the List::NAME_MAX_LENGTH validation at the database level
class AddNameLimitToLists < ActiveRecord::Migration[8.1]
  def up
    change_column :lists, :name, :string, limit: 70, null: false
  end

  def down
    change_column :lists, :name, :string, null: false
  end
end
