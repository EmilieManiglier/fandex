# frozen_string_literal: true

# Set when an admin edits the cast or crew of a work: the TMDB and AniList syncs then leave them untouched
class AddCreditsEditedAtToWorks < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :credits_edited_at, :datetime
  end
end
