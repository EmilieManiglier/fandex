# frozen_string_literal: true

# Moves the ratings and progressions of a main work to its seasons: once a main work has seasons, it is rated
# and tracked through them. Specials (season 0) are left out. A rating or progression the user already gave
# to the seasons wins. Rows are moved in bulk, and the global ratings recalculated once at the end.
class MainWorkActionsTransfer < ApplicationService
  def initialize(main_work)
    super()
    @main_work = main_work
  end

  def call
    return if seasons.empty?

    WorkRating.transaction do
      move_ratings
      move_progresses
    end
    [seasons.first, main_work].each(&:recalculate_global_rating!)
  end

  private

  attr_reader :main_work

  def seasons
    @seasons ||= main_work.seasons.where(season_number: 1..).order(:season_number).to_a
  end

  # The rating of the main work goes to the first season
  def move_ratings
    ratings = WorkRating.where(work: main_work).to_a
    return if ratings.empty?

    WorkRating.where(work: main_work).delete_all
    rated_user_ids = WorkRating.where(work: seasons.first, user_id: ratings.map(&:user_id)).pluck(:user_id)
    rows = ratings.reject { |rating| rated_user_ids.include?(rating.user_id) }.map do |rating|
      { user_id: rating.user_id, work_id: seasons.first.id, score: rating.score, created_at: rating.created_at }
    end
    # Bulk insert of rows built from valid ones, without the global rating recalculation of each callback
    WorkRating.insert_all!(rows) if rows.any? # rubocop:disable Rails/SkipsModelValidations
  end

  def move_progresses
    progresses = WorkProgress.where(work: main_work).to_a
    return if progresses.empty?

    WorkProgress.where(work: main_work).delete_all
    trackable_seasons = seasons.select(&:trackable_progress?)
    return if trackable_seasons.empty?

    tracked_user_ids = WorkProgress.where(work: trackable_seasons, user_id: progresses.map(&:user_id))
                                   .distinct.pluck(:user_id)
    rows = progresses.reject { |progress| tracked_user_ids.include?(progress.user_id) }
                     .flat_map { |progress| progress_rows(progress, trackable_seasons) }
    # Bulk insert of rows built from valid ones: progress_rows keeps each one within its season total
    WorkProgress.insert_all!(rows) if rows.any? # rubocop:disable Rails/SkipsModelValidations
  end

  # The main work progression counted the episodes of every season: it fills the seasons in order. A season
  # without known total (not aired yet) takes what is left, and what exceeds the known totals is dropped.
  def progress_rows(progress, trackable_seasons)
    remaining = progress.current_unit

    trackable_seasons.each_with_index.filter_map do |season, index|
      next if remaining.zero? && index.positive?

      total = WorkProgress.known_total_of(season)
      current_unit = total ? [remaining, total].min : remaining
      remaining -= current_unit
      { user_id: progress.user_id, work_id: season.id, current_unit: current_unit }
    end
  end
end
