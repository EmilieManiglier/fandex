# frozen_string_literal: true

# The List model represents a user's list of seasons and works.
# It belongs to a user and has many seasons through user season entries.
# It also has many works through list_works.
# A list is uniquely identified by its slug within a user.
# Default lists ("Favoris", "À voir", "Vu") are auto-lists created for every user, which cannot be deleted.
# Their slug never changes so they stay identifiable once renamed.
# "Favoris" is locked: its name and slug are reserved and it cannot be renamed.
class List < ApplicationRecord
  FAVORITES_SLUG = 'favorites'
  TO_WATCH_SLUG = 'to-watch'
  WATCHED_SLUG = 'watched'
  NAME_MAX_LENGTH = 70

  DEFAULT_LISTS = {
    FAVORITES_SLUG => 'Favoris',
    TO_WATCH_SLUG => 'À voir',
    WATCHED_SLUG => 'Vu'
  }.freeze

  # A work can only be in one of these lists at a time
  EXCLUSIVE_LIST_SLUGS = {
    TO_WATCH_SLUG => WATCHED_SLUG,
    WATCHED_SLUG => TO_WATCH_SLUG
  }.freeze

  belongs_to :user

  # Deleted in one query: they have no destroy callbacks
  has_many :user_season_entries, dependent: :delete_all
  has_many :seasons, through: :user_season_entries
  has_many :list_works, dependent: :delete_all
  has_many :works, through: :list_works

  validates :name, :slug, presence: true
  validates :name, length: { maximum: NAME_MAX_LENGTH }
  validates :slug, uniqueness: { scope: :user_id }
  validates :name, uniqueness: { scope: :user_id, case_sensitive: false }, unless: :uses_favorites_name?
  validate :cannot_have_favorites_slug, on: :create, unless: :is_auto_list?
  validate :cannot_have_favorites_name, unless: :favorites?

  before_validation :generate_slug, if: :should_generate_slug?
  before_destroy :prevent_default_list_deletion

  scope :favorites, -> { where(slug: FAVORITES_SLUG, is_auto_list: true) }
  scope :default_lists, -> { where(slug: DEFAULT_LISTS.keys, is_auto_list: true) }
  scope :custom, -> { where(is_auto_list: false) }
  scope :default_first, -> { order(is_auto_list: :desc, created_at: :asc, id: :asc) }

  # Ids of the given works in the "À voir" and "Vu" lists of the user, by list slug, a season counting with its
  # main work. Nil without user, so that the works of a signed out visitor are neither in nor out of these lists.
  def self.status_work_ids_for(user:, works:)
    return nil unless user

    work_ids = works.flat_map { |work| [work.id, work.parent_work_id] }.compact
    slug_and_work_ids = ListWork.joins(:list)
                                .where(work_id: work_ids,
                                       lists: { user_id: user.id, slug: EXCLUSIVE_LIST_SLUGS.keys, is_auto_list: true })
                                .pluck('lists.slug', :work_id)
    EXCLUSIVE_LIST_SLUGS.keys.index_with do |slug|
      slug_and_work_ids.filter_map { |list_slug, work_id| work_id if list_slug == slug }.to_set
    end
  end

  def favorites?
    slug == FAVORITES_SLUG && is_auto_list?
  end

  def exclusive_list_slug
    EXCLUSIVE_LIST_SLUGS[slug] if is_auto_list?
  end

  # True while a default list still has the name it was created with
  def default_name?
    is_auto_list? && DEFAULT_LISTS[slug] == name
  end

  private

  def should_generate_slug?
    slug.blank? || (persisted? && !is_auto_list? && will_save_change_to_name?)
  end

  def generate_slug
    self.slug = name&.parameterize
  end

  def cannot_have_favorites_slug
    return unless slug == FAVORITES_SLUG

    errors.add(:slug, 'is reserved for the default favorites list')
  end

  # The favorites list is hidden from the lists index, so its name gets a dedicated error
  def uses_favorites_name?
    !favorites? && name.to_s.casecmp?(DEFAULT_LISTS[FAVORITES_SLUG])
  end

  def cannot_have_favorites_name
    errors.add(:name, :reserved) if uses_favorites_name?
  end

  # Still deleted along with its user, when the account is deleted
  def prevent_default_list_deletion
    return if !is_auto_list? || !DEFAULT_LISTS.key?(slug) || destroyed_by_association

    errors.add(:base, 'Cannot delete a default list')
    throw(:abort)
  end
end
