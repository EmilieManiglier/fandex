# frozen_string_literal: true

# Moves the ratings and progressions of a main work to its single season: once a main work has seasons,
# it is rated and tracked through them. A rating or progression the user already gave to the season wins.
class MainWorkActionsTransfer < ApplicationService
  def initialize(season)
    super()
    @season = season
  end

  def call
    season.parent_work.work_ratings.find_each { |rating| move_rating(rating) }
    season.parent_work.work_progresses.find_each { |progress| move_progress(progress) }
  end

  private

  attr_reader :season

  def move_rating(rating)
    rating.destroy!
    return if WorkRating.exists?(user_id: rating.user_id, work: season)

    WorkRating.create!(user_id: rating.user_id, work: season, score: rating.score, created_at: rating.created_at)
  end

  # The progression of the main work may count episodes of later seasons: it is capped to the season total
  def move_progress(progress)
    progress.destroy!
    return if !season.trackable_progress? || WorkProgress.exists?(user_id: progress.user_id, work: season)

    total = WorkProgress.known_total_of(season)
    current_unit = total ? [progress.current_unit, total].min : progress.current_unit
    WorkProgress.create!(user_id: progress.user_id, work: season, current_unit: current_unit)
  end
end
