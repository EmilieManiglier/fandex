# frozen_string_literal: true

# Makes list names unique per user (case insensitive).
# Existing duplicates are renamed first with the first free numeric suffix ("Vu (2)", "Vu (3)"...):
# default lists keep their name, then the oldest list keeps it.
class AddUniqueNameIndexToLists < ActiveRecord::Migration[8.1]
  def up
    duplicate_lists.each do |id, user_id, name|
      execute <<~SQL.squish
        UPDATE lists SET name = #{connection.quote(free_name(user_id, name))}, updated_at = NOW()
        WHERE id = #{connection.quote(id)}
      SQL
    end

    add_index :lists, 'user_id, LOWER(name)', unique: true, name: 'index_lists_on_user_id_and_lower_name'
  end

  def down
    remove_index :lists, name: 'index_lists_on_user_id_and_lower_name'
  end

  private

  def duplicate_lists
    select_rows(<<~SQL.squish)
      SELECT id, user_id, name
      FROM (
        SELECT id, user_id, name, ROW_NUMBER() OVER (
          PARTITION BY user_id, LOWER(name)
          ORDER BY is_auto_list DESC, created_at ASC, id ASC
        ) AS position
        FROM lists
      ) AS ranked_lists
      WHERE position > 1
      ORDER BY id
    SQL
  end

  # Checked against the current state of the table, so names given to previous duplicates are taken into account
  def free_name(user_id, name)
    (2..).lazy.map { |position| "#{name} (#{position})" }.find { |candidate| !name_taken?(user_id, candidate) }
  end

  def name_taken?(user_id, name)
    select_value(<<~SQL.squish).present?
      SELECT 1 FROM lists
      WHERE user_id = #{connection.quote(user_id)} AND LOWER(name) = LOWER(#{connection.quote(name)})
      LIMIT 1
    SQL
  end
end
