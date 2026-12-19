# frozen_string_literal: true

# Adds a work of a list to other lists of the same user, all at once: the work either lands in every target
# list or in none of them. A move also removes it from the source list, a copy keeps it there.
class ListWorkTransfer
  class Error < StandardError
  end

  EXCLUSIVE_LISTS_ERROR = 'A work cannot be in both "À voir" and "Vu"'

  def initialize(list:, work:, target_slugs:, keep_in_list: false)
    @list = list
    @work = work
    @target_slugs = target_slugs.uniq
    @keep_in_list = keep_in_list
  end

  def call
    list.list_works.find_by!(work: work)
    validate_targets!

    ListWork.transaction do
      targets.each { |target| target.list_works.find_or_create_by!(work: work.listed_in(target)) }
      # Adding the work to an exclusive default list ("À voir" / "Vu") may have already removed it from the source
      list.list_works.where(work: work).destroy_all unless keep_in_list
    end
  rescue ActiveRecord::RecordInvalid => e
    # e.g. a season copied to a list already holding its main work
    raise Error, e.record.errors.full_messages.to_sentence
  end

  private

  attr_reader :list, :work, :target_slugs, :keep_in_list

  def targets
    @targets ||= list.user.lists.where(slug: target_slugs).where.not(id: list.id).to_a
  end

  def validate_targets!
    raise Error, 'Target lists must be other lists of the user' if targets.size != target_slugs.size
    raise Error, EXCLUSIVE_LISTS_ERROR if exclusive_targets?
    # A copy to the exclusive list of the source would remove the work from the source
    raise Error, EXCLUSIVE_LISTS_ERROR if keep_in_list && targets.any? { |target| exclusive?(list, target) }
  end

  def exclusive_targets?
    targets.any? { |target| targets.any? { |other| exclusive?(target, other) } }
  end

  def exclusive?(first_list, second_list)
    second_list.is_auto_list? && first_list.exclusive_list_slug == second_list.slug
  end
end
