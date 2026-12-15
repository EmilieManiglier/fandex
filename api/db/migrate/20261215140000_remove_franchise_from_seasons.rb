# frozen_string_literal: true

# Seasons can no longer belong to a franchise (they follow their main work): existing links are removed
# and the works count of the franchises is computed again.
class RemoveFranchiseFromSeasons < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE works SET franchise_id = NULL WHERE parent_work_id IS NOT NULL AND franchise_id IS NOT NULL
    SQL

    execute <<~SQL.squish
      UPDATE franchises
      SET works_count = (SELECT COUNT(*) FROM works WHERE works.franchise_id = franchises.id)
    SQL
  end

  def down
    # The removed links cannot be restored
  end
end
