# frozen_string_literal: true

class AddListWorksCountToLists < ActiveRecord::Migration[8.1]
  def up
    add_column :lists, :list_works_count, :integer, default: 0, null: false

    execute <<~SQL.squish
      UPDATE lists
      SET list_works_count = counts.count
      FROM (
        SELECT list_id, COUNT(*) AS count
        FROM list_works
        GROUP BY list_id
      ) AS counts
      WHERE lists.id = counts.list_id
    SQL
  end

  def down
    remove_column :lists, :list_works_count
  end
end
