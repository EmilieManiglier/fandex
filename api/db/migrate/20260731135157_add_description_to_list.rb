# frozen_string_literal: true

class AddDescriptionToList < ActiveRecord::Migration[8.1]
  def change
    add_column :lists, :description, :string, limit: 75, null: true
  end
end
