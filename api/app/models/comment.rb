# frozen_string_literal: true

# A user's private note about a work.
class Comment < ApplicationRecord
  belongs_to :user
  belongs_to :work

  validates :content, presence: true, length: { maximum: 5_000 }
  validates :visibility, inclusion: { in: ['private', 'public'] }
end
