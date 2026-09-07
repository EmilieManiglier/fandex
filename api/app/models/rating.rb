# frozen_string_literal: true

# Model representing a user's rating for a season
class Rating < ApplicationRecord
  belongs_to :user
  belongs_to :season

  validates :score, presence: true, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 10.0 }
  validates :season_id, uniqueness: { scope: :user_id }
end
