# frozen_string_literal: true

# The ListWork model represents the association between a list and a work.
class ListWork < ApplicationRecord
  belongs_to :list
  belongs_to :work

  validates :work_id, uniqueness: { scope: :list_id, message: 'is already in this list' }
end
