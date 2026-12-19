# frozen_string_literal: true

# Model representing the date on which a user watched (or read) a work. The date can be partial: only the year
# is required, since the month and the day are often unknown.
class WorkWatchDate < ApplicationRecord
  MIN_YEAR = 1900

  belongs_to :user
  belongs_to :work

  validates :year, numericality: { only_integer: true, greater_than_or_equal_to: MIN_YEAR }
  validates :month, numericality: { only_integer: true, in: 1..12 }, allow_nil: true
  validates :day, numericality: { only_integer: true, in: 1..31 }, allow_nil: true
  validates :work_id, uniqueness: { scope: :user_id }
  validate :day_requires_month
  validate :date_must_exist
  validate :date_must_not_be_in_future

  # Creates or updates the date on which the user watched a work. Returns the record, with errors when invalid.
  # The user row lock serializes concurrent requests of the same user, as in WorkProgress.track.
  def self.track(user:, work:, year:, month: nil, day: nil)
    transaction do
      User.where(id: user.id).lock.pick(:id)
      watch_date = find_or_initialize_by(user: user, work: work)
      watch_date.update(year: year, month: month.presence, day: day.presence)
      watch_date
    end
  end

  # Returns the date on which the user watched a work as a hash, nil when there is none
  def self.summary_for(user:, work:)
    return nil unless user

    watch_date = user.work_watch_dates.find_by(work: work)
    watch_date && WorkWatchDateSerializer.render_as_hash(watch_date)
  end

  private

  # First day of the known period, nil while the date is invalid
  def start_date
    parts = [year, month || 1, day || 1]
    return nil if year.nil? || (day && month.nil?) || !Date.valid_date?(*parts)

    Date.new(*parts)
  end

  def day_requires_month
    errors.add(:day, 'requires a month') if day.present? && month.blank?
  end

  def date_must_exist
    return if year.nil? || month.nil? || day.nil? || start_date

    errors.add(:day, 'is not a valid day of the month')
  end

  # A partial date is in the future only when its whole period is. A day of margin is left to the users whose
  # time zone is ahead of the application one: their today can already be tomorrow here.
  def date_must_not_be_in_future
    errors.add(:base, 'Watch date cannot be in the future') if start_date && start_date > Date.current.tomorrow
  end
end
