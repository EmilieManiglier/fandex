# frozen_string_literal: true

# Time a user spent watching (or reading) works, by work type. A work counts whole once in the "Vu" list, or up
# to the user progression otherwise. A runtime TMDB does not know (and the reading time of the mangas and manhwas,
# no source gives) is estimated: a season takes the runtime of its main work, else the standard runtime of the
# work type is used. The time estimated this way is returned apart, so that it can be shown as an estimate.
# A work watched several times (see WorkWatchCount) counts once per viewing: the time of the viewings
# after the first one is returned apart too, so that it can be shown as rewatch time.
# Each work type also details its time by original language and by genre, and lists the works left out of it.
class UserWatchStats < ApplicationService
  # Standard runtimes in minutes: a whole movie, an episode, or the reading of a chapter
  DEFAULT_RUNTIMES = { 'movie' => 110, 'serie' => 45, 'anime' => 24, 'manga' => 5, 'manhwa' => 4 }.freeze

  MAIN_WORK_PRELOADS = [:genres].freeze

  def initialize(user:)
    super()
    @user = user
  end

  def call
    works = parts.group_by { |part| part[:main_work] }.map { |main_work, work_parts| work_stats(main_work, work_parts) }
    preload_posters(works.select { |stats| stats[:uncounted] }.pluck(:work))
    by_type = Work.work_types.keys.index_with do |work_type|
      type_stats(works.select { |stats| stats[:work].work_type == work_type })
    end

    {
      total_minutes: by_type.values.sum { |stats| stats[:minutes] },
      estimated_minutes: by_type.values.sum { |stats| stats[:estimated_minutes] },
      rewatch_minutes: by_type.values.sum { |stats| stats[:rewatch_minutes] },
      by_type: by_type,
      default_runtimes: DEFAULT_RUNTIMES
    }
  end

  private

  # What the user watched, as parts of main works: a movie, a work without seasons, or a season.
  # A season or a work started but not in the "Vu" list counts up to the user progression.
  def parts
    watched = watched_works
    watched_ids = watched.to_set { |work, _watch_count| work.id }
    progresses = @user.work_progresses.where(current_unit: 1..)
                      .includes(work: [*MAIN_WORK_PRELOADS, { parent_work: MAIN_WORK_PRELOADS }]).to_a
    units_by_work_id = progresses.to_h { |progress| [progress.work_id, progress.current_unit] }

    started = progresses.map(&:work).reject { |work| watched_ids.include?(main_work_of(work).id) }
    watched.flat_map { |work, watch_count| watched_parts(work, units_by_work_id, watch_count) } +
      started.map { |work| part(work, units_by_work_id[work.id]) }
  end

  # Main works only, each with its watch count (1 when never changed): the default lists never hold seasons
  def watched_works
    list = @user.lists.find_by(slug: List::WATCHED_SLUG, is_auto_list: true)
    return [] unless list

    counts = @user.work_watch_counts.pluck(:work_id, :count).to_h
    list.works.includes(:seasons, *MAIN_WORK_PRELOADS).map { |work| [work, counts.fetch(work.id, 1)] }
  end

  # Specials (season 0) are left out, as everywhere the progression is counted. So are the seasons not aired yet:
  # a work whose seasons are all upcoming counts nothing
  def watched_parts(work, units_by_work_id, watch_count)
    return [part(work, 1, watch_count)] if work.movie?

    seasons = work.seasons.select { |season| season.season_number.to_i.positive? }
    return [watched_part(work, units_by_work_id, watch_count)] if seasons.empty?

    seasons.select { |season| aired_or_started?(season, units_by_work_id) }
           .map { |season| watched_part(season, units_by_work_id, watch_count) }
  end

  # A season without known total is not aired yet, unless the user already started it
  def aired_or_started?(season, units_by_work_id)
    WorkProgress.known_total_of(season).present? || units_by_work_id.key?(season.id)
  end

  # A watched work counts all its episodes or chapters, or the user progression while their number is unknown
  def watched_part(work, units_by_work_id, watch_count)
    part(work, WorkProgress.known_total_of(work) || units_by_work_id[work.id], watch_count)
  end

  # A season without runtime takes the one of its main work, often known from a single episode only: it is an
  # estimate as well
  def part(work, units, watch_count = 1)
    main_work = main_work_of(work)
    runtime = work.runtime || main_work.runtime || DEFAULT_RUNTIMES.fetch(main_work.work_type)

    { main_work: main_work, units: units, runtime: runtime, estimated: work.runtime.nil?, watch_count: watch_count }
  end

  def main_work_of(work)
    work.parent_work || work
  end

  # A part with an unknown number of episodes or chapters cannot be timed: its work is reported as not counted
  def work_stats(main_work, work_parts)
    counted, uncounted = work_parts.partition { |part| part[:units] }

    {
      work: main_work,
      minutes: minutes_of(counted),
      estimated_minutes: minutes_of(counted.select { |part| part[:estimated] }),
      rewatch_minutes: counted.sum { |part| part[:units] * part[:runtime] * (part[:watch_count] - 1) },
      units_count: counted.sum { |part| part[:units] },
      uncounted: uncounted.any?
    }
  end

  def minutes_of(work_parts)
    work_parts.sum { |part| part[:units] * part[:runtime] * part[:watch_count] }
  end

  def type_stats(works)
    timed_works = works.select { |stats| stats[:minutes].positive? }

    {
      **times_of(works),
      units_count: works.sum { |stats| stats[:units_count] },
      works_count: works.size,
      uncounted_works: works.select { |stats| stats[:uncounted] }.map { |stats| uncounted_work(stats) }
                            .sort_by { |work| I18n.transliterate(work[:title]).downcase },
      languages: languages_of(timed_works),
      genres: genres_of(timed_works)
    }
  end

  def languages_of(works)
    breakdown(works) { |work| [work.original_language.presence] }
      .map { |language, group| { language: language, **group } }
      .sort_by { |group| most_watched_first(group, group[:language].to_s) }
  end

  # A work counts in each of its genres
  def genres_of(works)
    breakdown(works, &:genres)
      .map { |genre, group| { slug: genre.slug, name: genre.name, **group } }
      .sort_by { |group| most_watched_first(group, group[:name]) }
  end

  # Time of the works grouped by the keys each work gives
  def breakdown(works)
    works.flat_map { |stats| yield(stats[:work]).map { |key| [key, stats] } }
         .group_by(&:first)
         .map { |key, entries| [key, group_stats(entries.map(&:last))] }
  end

  # Sort key of a group: the most watched first, ties ordered by label so that the order stays the same
  def most_watched_first(group, label)
    [-group[:minutes], -group[:works_count], label]
  end

  def group_stats(works)
    { **times_of(works), works_count: works.size }
  end

  # Time of the works, with the parts of it estimated and spent on rewatches
  def times_of(works)
    [:minutes, :estimated_minutes, :rewatch_minutes].index_with { |key| works.sum { |stats| stats[key] } }
  end

  # Only the works to complete show their poster: an uploaded one needs its attachment
  def preload_posters(works)
    ActiveRecord::Associations::Preloader.new(records: works, associations: { poster_image_attachment: :blob }).call
  end

  # A work whose number of episodes or chapters is unknown: the user can fill in their progression instead
  def uncounted_work(stats)
    work = stats[:work]

    { id: work.id, title: work.title, slug: work.slug, poster: work.poster_url }
  end
end
