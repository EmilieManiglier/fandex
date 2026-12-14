# frozen_string_literal: true

# Makes list names unique per user (case insensitive).
# Existing duplicates are renamed with a numeric suffix first: default lists keep their name,
# then the oldest list keeps it.
class AddUniqueNameIndexToLists < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE lists
      SET name = CONCAT(lists.name, ' (', duplicates.position, ')'), updated_at = NOW()
      FROM (
        SELECT id, ROW_NUMBER() OVER (
          PARTITION BY user_id, LOWER(name)
          ORDER BY is_auto_list DESC, created_at ASC, id ASC
        ) AS position
        FROM lists
      ) AS duplicates
      WHERE lists.id = duplicates.id AND duplicates.position > 1
    SQL

    add_index :lists, 'user_id, LOWER(name)', unique: true, name: 'index_lists_on_user_id_and_lower_name'
  end

  def down
    remove_index :lists, name: 'index_lists_on_user_id_and_lower_name'
  end
end
