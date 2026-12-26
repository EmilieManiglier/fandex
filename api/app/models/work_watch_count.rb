# frozen_string_literal: true

# Model representing the number of times a user watched (or read) a work, rewatches included. Only set once the
# user changes it: a work of the watched list without count was watched once. Kept when the work leaves the list.
class WorkWatchCount < ApplicationRecord
  MAX_COUNT = 99

  belongs_to :user
  belongs_to :work

  validates :count, numericality: { only_integer: true, in: 1..MAX_COUNT }
  validates :work_id, uniqueness: { scope: :user_id }

  # Creates or updates the count of the user for a work. Returns the record, with errors when invalid.
  # The user row lock serializes concurrent requests of the same user, as in WorkWatchDate.track.
  def self.track(user:, work:, count:)
    transaction do
      User.where(id: user.id).lock.pick(:id)
      watch_count = find_or_initialize_by(user: user, work: work)
      watch_count.update(count: count)
      watch_count
    end
  end

  # Times the user watched the work: the saved count, else 1 when the work is in their watched list.
  # Nil when the user never watched it.
  def self.count_for(user:, work:, watched:)
    return nil unless user

    user.work_watch_counts.find_by(work: work)&.count || (1 if watched)
  end
end
