# frozen_string_literal: true

# The List model represents a user's list of seasons and works.
# It belongs to a user and has many seasons through user season entries.
# It also has many works through list_works.
# A list is uniquely identified by its slug within a user.
# The "Favorites" list is a special auto-list that cannot be deleted.
class List < ApplicationRecord
  FAVORITES_SLUG = 'favorites'

  belongs_to :user

  has_many :user_season_entries, dependent: :destroy
  has_many :seasons, through: :user_season_entries
  has_many :list_works, dependent: :destroy
  has_many :works, through: :list_works

  validates :name, :slug, presence: true
  validates :slug, uniqueness: { scope: :user_id }
  validate :cannot_have_favorites_slug, on: :create, unless: :is_auto_list?

  before_validation :generate_slug, if: :should_generate_slug?
  before_destroy :prevent_favorites_deletion

  scope :favorites, -> { where(slug: FAVORITES_SLUG, is_auto_list: true) }
  scope :custom, -> { where(is_auto_list: false) }

  def favorites?
    slug == FAVORITES_SLUG && is_auto_list?
  end

  private

  def should_generate_slug?
    slug.blank? || (persisted? && will_save_change_to_name?)
  end

  def generate_slug
    self.slug = name&.parameterize
  end

  def cannot_have_favorites_slug
    return unless slug == FAVORITES_SLUG

    errors.add(:slug, 'is reserved for the default favorites list')
  end

  def prevent_favorites_deletion
    return unless favorites?

    errors.add(:base, 'Cannot delete the favorites list')
    throw(:abort)
  end
end
