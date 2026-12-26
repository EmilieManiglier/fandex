# frozen_string_literal: true

# The ListWork model represents the association between a list and a work.
# Adding a work to "À voir" removes it from "Vu" and vice versa.
class ListWork < ApplicationRecord
  belongs_to :list, counter_cache: true
  belongs_to :work

  validates :work_id, uniqueness: { scope: :list_id, message: 'is already in this list' }
  validate :season_must_suit_the_list, if: -> { work&.parent_work_id? }

  before_validation :lock_user_lists, on: :create, if: :list
  after_create :remove_from_exclusive_list
  # The whole main work replaces the seasons of it already in the list
  after_create :remove_seasons_of_work, unless: -> { work.parent_work_id? }

  PREVIEW_SIZE = 3
  PREVIEW_WORK_INCLUDES = [
    :genres, :rich_text_synopsis, { poster_image_attachment: :blob, banner_image_attachment: :blob }
  ].freeze

  # Slug of the default list holding the work for the user ("Vu" or "À voir"), nil when in none of them.
  # Seasons are never there: their main work is.
  def self.status_slug_for(user:, work:)
    return nil unless user

    joins(:list).where(work: work, lists: { user_id: user.id, slug: List::EXCLUSIVE_LIST_SLUGS.keys,
                                            is_auto_list: true })
                .pick('lists.slug')
  end

  # Returns { list_id => [work slugs] } in a single query
  def self.work_slugs_by_list(list_ids)
    joins(:work)
      .where(list_id: list_ids)
      .pluck(:list_id, 'works.slug')
      .group_by(&:first)
      .transform_values { |rows| rows.map(&:last) }
  end

  # Returns { list_id => [works] } with the latest works added to each list
  def self.preview_works_by_list(list_ids, limit: PREVIEW_SIZE)
    ranked = where(list_id: list_ids).select(
      'list_works.*, ROW_NUMBER() OVER (PARTITION BY list_id ORDER BY created_at DESC, id DESC) AS position'
    )

    from(ranked, :list_works)
      .where(list_works: { position: ..limit })
      .order(:list_id, :position)
      .includes(work: PREVIEW_WORK_INCLUDES)
      .group_by(&:list_id)
      .transform_values { |list_works| list_works.map(&:work) }
  end

  private

  # A list never holds both a main work and one of its seasons, so that they never appear twice
  def season_must_suit_the_list
    if list&.is_auto_list?
      errors.add(:work, 'cannot be a season in a default list, add its main work instead')
    elsif work.only_season?
      errors.add(:work, 'is the only season of its main work, add its main work instead')
    elsif list && ListWork.exists?(list: list, work_id: work.parent_work_id)
      errors.add(:work, 'belongs to a main work already in this list')
    end
  end

  def remove_seasons_of_work
    list.list_works.where(work_id: Work.where(parent_work_id: work_id).select(:id)).destroy_all
  end

  # Serializes concurrent additions to the lists of the same user: without this row lock, two transactions could
  # both miss each other's uncommitted insert, and keep a work in both "À voir" and "Vu", or a main work and one of
  # its seasons in the same list. Taken before the validations and held until commit, so that the second
  # transaction validates against the first one's row.
  def lock_user_lists
    User.where(id: list.user_id).lock.pick(:id)
  end

  def remove_from_exclusive_list
    exclusive_slug = list.exclusive_list_slug
    return unless exclusive_slug

    ListWork.joins(:list)
            .where(work_id: work_id, lists: { user_id: list.user_id, slug: exclusive_slug, is_auto_list: true })
            .destroy_all
  end
end
