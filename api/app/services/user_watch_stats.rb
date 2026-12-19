# frozen_string_literal: true

# Time a user spent watching (or reading) works, by work type. A work counts whole once in the "Vu" list, or up
# to the user progression otherwise. A runtime TMDB does not know (and the reading time of the mangas and manhwas,
# no source gives) is estimated: a season takes the runtime of its main work, else the standard runtime of the
# work type is used. The time estimated this way is returned apart, so that it can be shown as an estimate.
class UserWatchStats < ApplicationService
  # Standard runtimes in minutes: a whole movie, an episode, or the reading of a chapter
  DEFAULT_RUNTIMES = { 'movie' => 110, 'serie' => 45, 'anime' => 24, 'manga' => 5, 'manhwa' => 4 }.freeze

  def initialize(user:)
    super()
    @user = user
  end

  def call
    totals = Work.work_types.keys.index_with { { minutes: 0, estimated_minutes: 0, units_count: 0 } }
    work_ids = Work.work_types.keys.index_with { { counted: Set.new, uncounted: Set.new } }

    parts.each { |part| add_part(totals[part[:work_type]], work_ids[part[:work_type]], part) }

    by_type = totals.to_h do |work_type, type_totals|
      ids = work_ids[work_type]
      [work_type, type_totals.merge(works_count: (ids[:counted] | ids[:uncounted]).size,
                                    uncounted_works_count: ids[:uncounted].size)]
    end

    {
      total_minutes: by_type.values.sum { |stats| stats[:minutes] },
      estimated_minutes: by_type.values.sum { |stats| stats[:estimated_minutes] },
      by_type: by_type,
      default_runtimes: DEFAULT_RUNTIMES
    }
  end

  private

  # What the user watched, as parts of main works: a movie, a work without seasons, or a season.
  # A season or a work started but not in the "Vu" list counts up to the user progression.
  def parts
    watched = watched_works
    watched_ids = watched.to_set(&:id)
    progresses = @user.work_progresses.where(current_unit: 1..).includes(work: :parent_work).to_a
    units_by_work_id = progresses.to_h { |progress| [progress.work_id, progress.current_unit] }

    started = progresses.map(&:work).reject { |work| watched_ids.include?(main_work_of(work).id) }
    watched.flat_map { |work| watched_parts(work, units_by_work_id) } +
      started.map { |work| part(work, units_by_work_id[work.id]) }
  end

  # Main works only: the default lists never hold seasons
  def watched_works
    list = @user.lists.find_by(slug: List::WATCHED_SLUG, is_auto_list: true)
    list ? list.works.includes(:seasons).to_a : []
  end

  # Specials (season 0) are left out, as everywhere the progression is counted
  def watched_parts(work, units_by_work_id)
    return [part(work, 1)] if work.movie?

    seasons = work.seasons.select { |season| season.season_number.to_i.positive? }
    seasons.presence&.map { |season| watched_part(season, units_by_work_id) } || [watched_part(work, units_by_work_id)]
  end

  # A watched work counts all its episodes or chapters, or the user progression while their number is unknown
  def watched_part(work, units_by_work_id)
    part(work, WorkProgress.known_total_of(work) || units_by_work_id[work.id])
  end

  # A season without runtime takes the one of its main work, often known from a single episode only: it is an
  # estimate as well
  def part(work, units)
    main_work = main_work_of(work)
    runtime = work.runtime || main_work.runtime || DEFAULT_RUNTIMES.fetch(main_work.work_type)

    { work_type: main_work.work_type, main_work_id: main_work.id, units: units, runtime: runtime,
      estimated: work.runtime.nil? }
  end

  def main_work_of(work)
    work.parent_work || work
  end

  # A part with an unknown number of episodes or chapters cannot be timed: its work is reported as not (fully)
  # counted, even when its other seasons are
  def add_part(totals, work_ids, part)
    return work_ids[:uncounted] << part[:main_work_id] unless part[:units]

    minutes = part[:units] * part[:runtime]
    work_ids[:counted] << part[:main_work_id]
    totals[:units_count] += part[:units]
    totals[:minutes] += minutes
    totals[:estimated_minutes] += minutes if part[:estimated]
  end
end
