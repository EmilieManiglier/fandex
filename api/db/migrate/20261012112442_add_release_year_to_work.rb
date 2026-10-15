# frozen_string_literal: true

class AddReleaseYearToWork < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :release_year, :integer, null: true
  end
end
