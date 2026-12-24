# frozen_string_literal: true

# Set when an admin edits the keywords of a work: the TMDB and AniList syncs then leave them untouched
class AddKeywordsEditedAtToWorks < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :keywords_edited_at, :datetime
  end
end
