# frozen_string_literal: true

# The UserSeasonEntry model represents a user's entry for a specific season in their list.
# It tracks the status of the season (e.g., to watch, watching, completed)
# and ensures that each user can only have one entry per season per list.
class UserSeasonEntry < ApplicationRecord
  belongs_to :user
  belongs_to :season
  belongs_to :list

  enum :status, {
    to_watch: 'to_watch',
    watching: 'watching',
    completed: 'completed',
    dropped: 'dropped',
    paused: 'paused'
  }

  validates :status, presence: true
  validates :season_id, uniqueness: { scope: [:user_id, :list_id] }

  # Ensure the list belongs to the user making the entry
  validate :list_must_belong_to_user

  private

  def list_must_belong_to_user
    errors.add(:list, 'must belong to the current user') if list&.user_id != user_id
  end
end
