# frozen_string_literal: true

# Model representing how far a user is in a work: the last episode watched (series, animes)
# or the last chapter read (mangas, manhwas). Movies have no progression.
class WorkProgress < ApplicationRecord
  belongs_to :user
  belongs_to :work

  validates :current_unit, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :work_id, uniqueness: { scope: :user_id }
  validate :work_must_be_trackable
  validate :work_must_not_be_tracked_by_seasons
  validate :current_unit_within_total

  # Creates or updates the user progression in a work. Returns the progression, with errors when invalid.
  # The user row lock serializes concurrent requests of the same user: without it, two requests creating the
  # first progression could both miss each other's uncommitted insert and fail on the unique index.
  def self.track(user:, work:, current_unit:)
    transaction do
      User.where(id: user.id).lock.pick(:id)
      progress = find_or_initialize_by(user: user, work: work)
      progress.update(current_unit: current_unit)
      progress
    end
  end

  # Returns the user progression in a work as a hash, nil when there is none.
  # A main work with seasons has no progression of its own: it sums the progressions of its seasons.
  def self.summary_for(user:, work:)
    return nil unless user && work.trackable_progress?
    return seasons_summary(user: user, work: work) if work.tracked_by_seasons?

    progress = user.work_progresses.find_by(work: work)
    progress && WorkProgressSerializer.render_as_hash(progress)
  end

  # The total is only known when every season has a known number of episodes
  def self.seasons_summary(user:, work:)
    seasons = work.seasons.to_a
    current_units = user.work_progresses.where(work: seasons).pluck(:work_id, :current_unit).to_h
    return nil if current_units.empty?

    totals = seasons.to_h { |season| [season.id, known_total_of(season)] }
    total = totals.values.all? ? totals.values.sum : nil
    current_unit = current_units.values.sum
    completed_seasons = totals.count do |season_id, season_total|
      season_total && current_units[season_id].to_i >= season_total
    end

    {
      current_unit: current_unit,
      total: total,
      unit: work.progress_unit,
      percentage: percentage_of(current_unit, total),
      completed_seasons: completed_seasons,
      seasons_count: seasons.size
    }
  end

  # A total of 0 (e.g. an upcoming series) is unknown, not a work without episodes
  def self.known_total_of(work)
    total = work&.progress_total
    total if total.present? && total.positive?
  end

  # Capped at 100 when the total was lowered below the user progression
  def self.percentage_of(current_unit, total)
    return nil unless total

    [((current_unit.to_f / total) * 100).round, 100].min
  end

  # Percentage of the work completed, nil when the total is unknown (e.g. an ongoing manga)
  def percentage
    self.class.percentage_of(current_unit, known_total)
  end

  private

  def known_total
    self.class.known_total_of(work)
  end

  def work_must_be_trackable
    errors.add(:work, 'does not have episodes or chapters') if work && !work.trackable_progress?
  end

  def work_must_not_be_tracked_by_seasons
    errors.add(:work, 'is tracked season by season') if work&.tracked_by_seasons?
  end

  def current_unit_within_total
    total = known_total
    return if total.nil? || current_unit.blank?

    errors.add(:current_unit, "must be less than or equal to #{total}") if current_unit > total
  end
end
