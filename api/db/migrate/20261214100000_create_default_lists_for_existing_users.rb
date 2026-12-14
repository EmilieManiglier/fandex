# frozen_string_literal: true

# Backfills the "À voir" and "Vu" default lists for every existing user.
# A custom list already using one of these slugs is promoted to a default list
# so that its works are kept.
class CreateDefaultListsForExistingUsers < ActiveRecord::Migration[8.1]
  DEFAULT_LISTS = { 'to-watch' => 'À voir', 'watched' => 'Vu' }.freeze

  def up
    DEFAULT_LISTS.each do |slug, name|
      execute <<~SQL.squish
        INSERT INTO lists (user_id, name, slug, is_auto_list, is_public, created_at, updated_at)
        SELECT users.id, #{connection.quote(name)}, #{connection.quote(slug)}, TRUE, FALSE, NOW(), NOW()
        FROM users
        ON CONFLICT (user_id, slug)
        DO UPDATE SET is_auto_list = TRUE, name = EXCLUDED.name, updated_at = NOW()
      SQL
    end
  end

  def down
    # Turn them back into regular lists instead of deleting them to avoid losing works
    execute <<~SQL.squish
      UPDATE lists SET is_auto_list = FALSE
      WHERE slug IN (#{DEFAULT_LISTS.keys.map { |slug| connection.quote(slug) }.join(', ')})
    SQL
  end
end
