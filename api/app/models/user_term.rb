# frozen_string_literal: true

# Join table between user and term.
# Without user, the acceptance of a deleted account: kept anonymized, as the history of the acceptances
class UserTerm < ApplicationRecord
  belongs_to :term, counter_cache: true
  belongs_to :user, optional: true

  validates :user, presence: true, on: :create
  validates :term, uniqueness: { scope: :user }, if: :user

  scope :anonymized, -> { where(user_id: nil) }
end
