# frozen_string_literal: true

# Duration of a work in minutes: the whole movie, or the average episode of a series, an anime or a season.
# runtime_synced_at records when TMDB was asked for it, so that works TMDB has no duration for are not requested
# again on every sync.
class AddRuntimeToWorks < ActiveRecord::Migration[8.1]
  def change
    change_table :works, bulk: true do |t|
      t.integer :runtime
      t.datetime :runtime_synced_at
    end
  end
end
