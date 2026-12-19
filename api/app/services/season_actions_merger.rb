# frozen_string_literal: true

# Moves the user actions made on seasons to the level they now belong to:
# - default lists (favorites, "À voir", "Vu") hold main works only, a list never holds both a main work and
#   one of its seasons, and the only season of a main work is listed as its main work: such season entries
#   are replaced by their main work;
# - a main work with a single regular season (specials left out) is rated and tracked through that season:
#   its ratings and progressions move to the season (see MainWorkActionsTransfer).
# A main work with several seasons keeps its ratings, used until the user rates its seasons.
# Global ratings of the main works with seasons are then recalculated, since they now average season ratings.
class SeasonActionsMerger < ApplicationService
  def call
    ActiveRecord::Base.transaction do
      season_list_works.find_each { |list_work| move_to_main_work(list_work) if misplaced?(list_work) }
      Work.where(id: single_regular_season_main_work_ids).find_each { |work| MainWorkActionsTransfer.call(work) }
    end

    Work.where(id: Work.where.not(parent_work_id: nil).select(:parent_work_id)).find_each(&:recalculate_global_rating!)
  end

  private

  def season_list_works
    ListWork.joins(:work).where.not(works: { parent_work_id: nil }).includes(:list, :work)
  end

  def single_regular_season_main_work_ids
    Work.where.not(parent_work_id: nil).where(season_number: 1..).group(:parent_work_id).having('COUNT(*) = 1')
        .select(:parent_work_id)
  end

  # Seasons that are the only one of their main work, queried once rather than once per list entry
  def only_season_ids
    @only_season_ids ||= Work.where(
      parent_work_id: Work.where.not(parent_work_id: nil).group(:parent_work_id).having('COUNT(*) = 1')
                          .select(:parent_work_id)
    ).ids.to_set
  end

  def misplaced?(list_work)
    season = list_work.work
    list_work.list.is_auto_list? || only_season_ids.include?(season.id) ||
      list_work.list.list_works.exists?(work_id: season.parent_work_id)
  end

  # Keeps the date the season was added, so that the list order does not change
  def move_to_main_work(list_work)
    main_work = list_work.work.parent_work
    list = list_work.list
    list_work.destroy!
    return if list.list_works.exists?(work: main_work) || in_exclusive_list?(list, main_work)

    list.list_works.create!(work: main_work, created_at: list_work.created_at)
  end

  # The main work keeps its place in "À voir" or "Vu" rather than moving to the list of its season
  def in_exclusive_list?(list, work)
    exclusive_slug = list.exclusive_list_slug
    return false unless exclusive_slug

    ListWork.joins(:list).exists?(work: work,
                                  lists: { user_id: list.user_id, slug: exclusive_slug, is_auto_list: true })
  end
end
