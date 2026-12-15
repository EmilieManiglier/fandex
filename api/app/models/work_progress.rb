# frozen_string_literal: true

# Model representing how far a user is in a work: the last episode watched (series, animes)
# or the last chapter read (mangas, manhwas). Movies have no progression.
class WorkProgress < ApplicationRecord
  belongs_to :user
  belongs_to :work

  validates :current_unit, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :work_id, uniqueness: { scope: :user_id }
  validate :work_must_be_trackable
  validate :current_unit_within_total

  # Percentage of the work completed, nil when the total is unknown (e.g. an ongoing manga)
  def percentage
    total = work.progress_total
    return nil if total.blank? || total.zero?

    ((current_unit.to_f / total) * 100).round
  end

  private

  def work_must_be_trackable
    errors.add(:work, 'does not have episodes or chapters') if work && !work.trackable_progress?
  end

  def current_unit_within_total
    total = work&.progress_total
    return if total.blank? || current_unit.blank?

    errors.add(:current_unit, "must be less than or equal to #{total}") if current_unit > total
  end
end
