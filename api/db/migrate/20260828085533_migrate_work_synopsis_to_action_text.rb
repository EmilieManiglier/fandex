# frozen_string_literal: true

class MigrateWorkSynopsisToActionText < ActiveRecord::Migration[8.1]
  def up
    # Migrate existing synopsis data to Action Text using raw SQL for safety
    execute <<~SQL.squish
      INSERT INTO action_text_rich_texts (record_type, record_id, name, body, created_at, updated_at)
      SELECT 'Work', id, 'synopsis', synopsis, NOW(), NOW()
      FROM works
      WHERE synopsis IS NOT NULL AND synopsis != ''
    SQL

    # Remove the old synopsis column
    remove_column :works, :synopsis
  end

  def down
    add_column :works, :synopsis, :text

    # Migrate Action Text data back to column
    execute <<~SQL.squish
      UPDATE works
      SET synopsis = action_text_rich_texts.body
      FROM action_text_rich_texts
      WHERE action_text_rich_texts.record_type = 'Work'
        AND action_text_rich_texts.record_id = works.id
        AND action_text_rich_texts.name = 'synopsis'
    SQL

    # Remove Action Text records
    execute <<~SQL.squish
      DELETE FROM action_text_rich_texts
      WHERE record_type = 'Work' AND name = 'synopsis'
    SQL
  end
end
