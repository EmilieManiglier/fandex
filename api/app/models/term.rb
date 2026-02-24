# frozen_string_literal: true

# Term model
class Term < ApplicationRecord
  has_many :user_terms, dependent: :destroy
  has_many :users, through: :users_terms

  has_rich_text :content

  validates :effective_at, :version, presence: true

  scope :effective_prior, ->(date) { where(effective_at: ..date).order(effective_at: :asc) }

  def self.latest_version
    effective_prior(DateTime.now).last
  end

  def self.ransackable_attributes(_auth_object = nil)
    ['effective_at', 'version']
  end
end
