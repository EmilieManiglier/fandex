# frozen_string_literal: true

class AddSeasonFieldsToWorks < ActiveRecord::Migration[8.1]
  def change
    add_reference :works, :parent_work, foreign_key: { to_table: :works }, index: true
    add_column :works, :season_number, :integer
    add_column :works, :episode_count, :integer
    add_column :works, :chapter_count, :integer

    add_index :works, [:parent_work_id, :season_number], unique: true
  end
end
