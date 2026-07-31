# frozen_string_literal: true

class AddDescriptionToList < ActiveRecord::Migration[8.1]
  def change
    add_column :lists, :description, :text, null: true
  end
end
