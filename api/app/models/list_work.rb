# frozen_string_literal: true

# The ListWork model represents the association between a list and a work.
# Adding a work to "À voir" removes it from "Vu" and vice versa.
class ListWork < ApplicationRecord
  belongs_to :list, counter_cache: true
  belongs_to :work

  validates :work_id, uniqueness: { scope: :list_id, message: 'is already in this list' }

  after_create :remove_from_exclusive_list

  private

  def remove_from_exclusive_list
    exclusive_slug = list.exclusive_list_slug
    return unless exclusive_slug

    ListWork.joins(:list)
            .where(work_id: work_id, lists: { user_id: list.user_id, slug: exclusive_slug, is_auto_list: true })
            .destroy_all
  end
end
