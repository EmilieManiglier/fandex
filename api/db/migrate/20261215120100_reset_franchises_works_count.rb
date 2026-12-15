# frozen_string_literal: true

# works_count was never maintained: it becomes a counter cache of Work#franchise and is computed once here
class ResetFranchisesWorksCount < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE franchises
      SET works_count = (SELECT COUNT(*) FROM works WHERE works.franchise_id = franchises.id)
    SQL
  end

  def down
    # Nothing to restore: the counter was not maintained before
  end
end
