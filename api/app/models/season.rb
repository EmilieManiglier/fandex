# frozen_string_literal: true

# The Season model represents a season of a work (series, anime, manga).
# It belongs to a work and has many user season entries and ratings.
# A season is uniquely identified by its number within a work.
class Season < ApplicationRecord
  belongs_to :work

  has_many :user_season_entries, dependent: :destroy
  has_many :ratings, dependent: :destroy

  # Users who have this season in at least one list
  has_many :users, through: :user_season_entries

  validates :number, presence: true
  validates :number, uniqueness: { scope: :work_id }
  validates :episode_count, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
end
