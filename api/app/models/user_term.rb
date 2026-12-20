# frozen_string_literal: true

# Join table between user and term
class UserTerm < ApplicationRecord
  belongs_to :term, counter_cache: true
  belongs_to :user

  validates :term, uniqueness: { scope: :user }
end
