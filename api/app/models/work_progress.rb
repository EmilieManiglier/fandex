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
      saved = progress.update(current_unit: current_unit)
      add_to_watched_list(user: user, work: work) if saved && (progress.just_started? || progress.just_completed?)
      progress
    end
  end

  # Marks a main work as watched at once: every season that can be completed is completed and the main work goes
  # to "Vu", which removes it from "À voir". Returns the number of completed seasons, 0 when none can be completed.
  def self.complete_seasons(user:, work:)
    seasons = completable_seasons(work)
    return 0 if seasons.empty?

    transaction do
      User.where(id: user.id).lock.pick(:id)
      seasons.each do |season|
        find_or_initialize_by(user: user, work: season).update!(current_unit: known_total_of(season))
      end
      add_to_watched_list(user: user, work: work)
    end
    seasons.size
  end

  # Number of seasons of a main work the user can still mark as watched (nil without user or seasons)
  def self.seasons_left_count(user:, work:)
    return nil unless user && work.tracked_by_seasons?

    seasons = completable_seasons(work)
    current_units = user.work_progresses.where(work: seasons).pluck(:work_id, :current_unit).to_h
    seasons.count { |season| current_units[season.id].to_i < known_total_of(season) }
  end

  # Seasons already aired, with a known number of episodes
  def self.completable_seasons(work)
    work.seasons.to_a.select { |season| season.aired? && known_total_of(season) }
  end

  # A work goes to the "Vu" list of the user from the first episode or chapter, which removes it from "À voir",
  # and again once its last episode or chapter is reached: a user who moves it back to "À voir" keeps it there
  # while going on, until they finish it.
  # Default lists hold main works only: a season adds its main work. Lists deleted before default lists were
  # locked are not created again.
  def self.add_to_watched_list(user:, work:)
    watched_list = user.lists.find_by(slug: List::WATCHED_SLUG, is_auto_list: true)
    watched_list&.list_works&.find_or_create_by(work: work.season_group)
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

  # Next season to follow of each main work the user started, as { main work id => season }, e.g.
  # { 12 => { season_number: 2, slug: 'show-saison-2', status: 'to_watch' } }. Started means the user has
  # a progression in one of its seasons. Specials (season 0) and seasons not aired yet are left out.
  def self.next_seasons_for(user:, works:)
    return {} unless user

    seasons = Work.where(parent_work_id: works.map(&:id)).where(season_number: 1..).order(:season_number).to_a
    current_units = user.work_progresses.where(work: seasons).pluck(:work_id, :current_unit).to_h

    seasons.group_by(&:parent_work_id).filter_map do |main_work_id, main_work_seasons|
      next_season = next_season_of(main_work_seasons, current_units)
      [main_work_id, next_season] if next_season
    end.to_h
  end

  # Statuses of the seasons of a main work, by list slug like List.status_work_ids_for (nil without user).
  # The work status alone is not enough: it goes to "Vu" from the first episode watched.
  def self.season_status_ids_for(user:, main_work:, seasons:)
    return nil if user.nil? || seasons.empty?

    added_at_by_slug = ListWork.joins(:list)
                               .where(work: main_work, lists: { user_id: user.id, slug: List::EXCLUSIVE_LIST_SLUGS.keys,
                                                                is_auto_list: true })
                               .pluck('lists.slug', :created_at).to_h
    current_units = user.work_progresses.where(work: seasons).pluck(:work_id, :current_unit).to_h
    watched_ids = watched_season_ids(seasons, current_units, added_at_by_slug[List::WATCHED_SLUG])
    to_watch_ids = added_at_by_slug.key?(List::TO_WATCH_SLUG) ? seasons.to_set(&:id) - watched_ids : Set.new

    { List::WATCHED_SLUG => watched_ids, List::TO_WATCH_SLUG => to_watch_ids }
  end

  # Seasons whose episodes (or chapters) are all watched. A work put in "Vu" without any progress was watched
  # at once: its seasons released by then are watched too, not the ones released later.
  def self.watched_season_ids(seasons, current_units, watched_at)
    watched = if watched_at && current_units.values.none?(&:positive?)
                seasons.select { |season| season.release_date.nil? || season.release_date <= watched_at.to_date }
              else
                seasons.select { |season| finished?(season, current_units[season.id]) }
              end
    watched.to_set(&:id)
  end

  def self.finished?(season, current_unit)
    total = known_total_of(season)
    total.present? && current_unit.to_i >= total
  end
  private_class_method :watched_season_ids, :finished?

  # Seasons are ordered by number: the first one left is the next to follow
  def self.next_season_of(seasons, current_units)
    return nil if seasons.none? { |season| current_units.key?(season.id) }

    season = seasons.find { |candidate| season_left?(candidate, current_units[candidate.id].to_i) }
    season && next_season_summary(season, current_units[season.id].to_i)
  end

  # A season without known total is not aired yet, unless the user already started it
  def self.season_left?(season, current_unit)
    total = known_total_of(season)
    total ? current_unit < total : current_unit.positive?
  end

  def self.next_season_summary(season, current_unit)
    {
      season_number: season.season_number,
      slug: season.slug,
      status: current_unit.positive? ? 'watching' : 'to_watch'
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

  # The first episode watched or chapter read was just saved, the progression being new or at 0 before
  def just_started?
    current_unit.to_i.positive? && current_unit_before_last_save.to_i.zero?
  end

  # The last episode or chapter has just been reached (never when the total is unknown)
  def just_completed?
    total = known_total
    !total.nil? && current_unit.to_i >= total && current_unit_before_last_save.to_i < total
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
