# frozen_string_literal: true

# Cast, crew (directors, creators, authors) and keywords of a work, imported from TMDB or AniList for display only:
# stored on the work rather than in people tables since they are neither searched nor shared between works
class AddCreditsAndKeywordsToWorks < ActiveRecord::Migration[8.1]
  def change
    change_table :works, bulk: true do |t|
      t.jsonb :cast_members, null: false, default: []
      t.jsonb :crew_members, null: false, default: []
      t.string :keywords, array: true, null: false, default: []
      t.datetime :credits_synced_at
    end
  end
end
