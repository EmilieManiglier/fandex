# frozen_string_literal: true

# Identifier of a franchise in an external API (e.g. a TMDB collection).
# A franchise can have several of them, an external id belongs to a single franchise.
class FranchiseExternalId < ApplicationRecord
  belongs_to :franchise, inverse_of: :external_ids

  enum :source, {
    tmdb: 'tmdb',
    anilist: 'anilist'
  }

  validates :source, :external_id, presence: true
  validates :external_id, uniqueness: { scope: :source }
end
