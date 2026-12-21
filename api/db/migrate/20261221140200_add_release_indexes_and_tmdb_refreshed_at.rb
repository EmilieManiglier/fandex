# frozen_string_literal: true

class AddReleaseIndexesAndTmdbRefreshedAt < ActiveRecord::Migration[8.1]
  def change
    # When the listed works were last refreshed from TMDB (see TmdbListedWorksRefresh)
    add_column :works, :tmdb_refreshed_at, :datetime
    # Releases of the day (see ReleaseNotifier)
    add_index :works, :release_date
    # Purge of the expired notifications
    add_index :notifications, :created_at
  end
end
