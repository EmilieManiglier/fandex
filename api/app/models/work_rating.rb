# frozen_string_literal: true

# Model representing a user's rating for a work
class WorkRating < ApplicationRecord
  belongs_to :user
  belongs_to :work

  validates :score, presence: true, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 10.0 }
  validates :work_id, uniqueness: { scope: :user_id }

  after_destroy :recalculate_work_global_rating
  after_save :recalculate_work_global_rating

  private

  def recalculate_work_global_rating
    work.recalculate_global_rating!
  end
end
