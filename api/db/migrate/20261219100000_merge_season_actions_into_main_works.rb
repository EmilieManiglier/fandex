# frozen_string_literal: true

# Seasons are kept out of default lists, and a main work with a single season is rated and tracked through that
# season: the existing season list entries, ratings and progressions move to their new level
# (see SeasonActionsMerger).
class MergeSeasonActionsIntoMainWorks < ActiveRecord::Migration[8.1]
  # The merger is only needed on databases holding user actions: a fresh database has none, so replaying this
  # migration never depends on the service as it will be later
  def up
    tables = ['list_works', 'work_ratings', 'work_progresses']
    return unless tables.any? { |table| select_value("SELECT 1 FROM #{table} LIMIT 1") }

    SeasonActionsMerger.call
  end

  # The season list entries, ratings and progressions that were moved cannot be told apart from the other ones
  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
