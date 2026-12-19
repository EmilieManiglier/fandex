# frozen_string_literal: true

# Seasons are no longer added to lists, and a main work with a single season is rated through that season:
# the existing season list entries and ratings are moved to their new level (see SeasonActionsMerger).
class MergeSeasonActionsIntoMainWorks < ActiveRecord::Migration[8.1]
  def up
    SeasonActionsMerger.call
  end

  def down
    # The season list entries and main work ratings that were moved cannot be told apart from the other ones
  end
end
