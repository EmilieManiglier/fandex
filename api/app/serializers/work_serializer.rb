# frozen_string_literal: true

# Serializer for Work model
class WorkSerializer < ApplicationSerializer
  identifier :slug

  fields :alternative_titles, :id, :slug, :title, :work_type

  # Nullable fields render null instead of the global '' default, to match the front types
  field :chapter_count, default: nil
  field :episode_count, default: nil
  field :global_rating, default: nil
  field :original_language, default: nil
  field :parent_work_id, default: nil
  field :release_date, default: nil
  field :release_year, default: nil
  field :season_number, default: nil
  field :status, default: nil

  field :synopsis, default: nil do |work|
    work.synopsis&.body&.to_trix_html
  end

  field :poster, default: nil, &:poster_url

  field :banner, default: nil, &:banner_url

  # Given by the works list for the signed in user (see WorkProgress.next_seasons_for)
  field :next_season, default: nil do |work, options|
    options[:next_seasons]&.[](work.id)
  end

  # Given for the signed in user by the works lists, seasons, franchises and people (see List.status_work_ids_for)
  field :watched, default: nil do |work, options|
    WorkSerializer.in_status_list?(work, options, List::WATCHED_SLUG)
  end

  field :to_watch, default: nil do |work, options|
    WorkSerializer.in_status_list?(work, options, List::TO_WATCH_SLUG)
  end

  field :user_rating, default: nil,
                      if: ->(_field_name, _work, options) { options.key?(:user_ratings) } do |work, options|
    options[:user_ratings][work.id]
  end

  field :genres do |work|
    work.genres.map do |genre|
      {
        id: genre.id,
        name: genre.name,
        slug: genre.slug
      }
    end
  end

  # What the signed in user did on the work, null without user
  view :user_tracking do
    field :user_rating, default: nil do |work, options|
      work.user_score(options[:current_user])
    end

    field :user_progress, default: nil do |work, options|
      WorkProgress.summary_for(user: options[:current_user], work: work)
    end

    # Seasons of a main work the user can still mark as watched at once
    field :user_seasons_left_count, default: nil do |work, options|
      WorkProgress.seasons_left_count(user: options[:current_user], work: work)
    end

    # Default list holding the work for the user: "watched", "to-watch" or null
    field :user_list_status, default: nil do |work, options|
      WorkSerializer.list_status_of(work, options)
    end

    field :user_watch_count, default: nil do |work, options|
      watched = WorkSerializer.list_status_of(work, options) == List::WATCHED_SLUG
      WorkWatchCount.count_for(user: options[:current_user], work: work, watched: watched)
    end

    field :user_release_alert, default: nil do |work, options|
      options[:current_user]&.release_alerts&.exists?(work: work)
    end

    field :user_watch_date, default: nil do |work, options|
      WorkWatchDate.summary_for(user: options[:current_user], work: work)
    end
  end

  view :page_actions do
    # Not released yet: the user can ask for a release alert
    field :upcoming_release, &:upcoming_release?

    # Default list holding the main work for the user ("watched", "to-watch" or null): default lists hold main
    # works only, so a season page shows the status of its main work
    field :user_main_list_status, default: nil do |work, options|
      next WorkSerializer.list_status_of(work, options) unless work.parent_work

      ListWork.status_slug_for(user: options[:current_user], work: work.parent_work)
    end
  end

  view :show do
    include_view :page_actions

    # Date on which an admin checked the number of episodes or chapters
    field :unit_count_updated_on, default: nil

    # Minutes of a movie, or of an average episode
    field :runtime, default: nil do |work|
      work.runtime || work.parent_work&.runtime
    end

    # Credits are only synced for main works: a season displays the ones of its main work
    [:cast_members, :crew_members, :keywords].each do |attribute|
      field(attribute) { |work| WorkSerializer.credits_of(work, attribute) }
    end

    include_view :user_tracking

    field :seasons do |work, options|
      WorkSerializer.seasons_of(work, options[:current_user])
    end

    field :parent_work, default: nil do |work|
      next nil unless work.parent_work

      WorkSerializer.render_as_json(work.parent_work)
    end

    # Seasons display the franchise of their main work. `inherited` keeps its id out of the season edit form,
    # since a season cannot have a franchise of its own.
    field :franchise, default: nil do |work, options|
      franchise = work.resolved_franchise
      next nil unless franchise

      {
        id: franchise.id,
        name: franchise.name,
        slug: franchise.slug,
        inherited: work.franchise_id.nil?,
        works: WorkSerializer.franchise_works_of(work, franchise, options[:current_user])
      }
    end
  end

  # Other works of the franchise, with the "Vu" / "À voir" status of each one for the user
  def self.franchise_works_of(work, franchise, user)
    works = franchise.works.where.not(id: work.season_group.id).with_serialized_associations.order(:release_date).to_a
    render_as_json(works, status_work_ids: List.status_work_ids_for(user: user, works: works),
                          user_ratings: user_ratings_for(user, works))
  end

  # Score of the user for each work, with the rules of Work#user_score (a main work averages its seasons)
  def self.user_ratings_for(user, works)
    return {} unless user

    works.to_h { |work| [work.id, work.user_score(user)] }
  end

  def self.render_show(work, current_user:)
    render(work, view: :show, current_user: current_user,
                 list_status: ListWork.status_slug_for(user: current_user, work: work))
  end

  # Given by render_show, looked up otherwise
  def self.list_status_of(work, options)
    return options[:list_status] if options.key?(:list_status)

    ListWork.status_slug_for(user: options[:current_user], work: work)
  end

  # Seasons of the main work, with the "Vu" / "À voir" status of each one for the user
  def self.seasons_of(work, user)
    main_work = work.season_group
    seasons = main_work.seasons.with_serialized_associations.order(:season_number).to_a
    render_as_json(seasons,
                   status_work_ids: WorkProgress.season_status_ids_for(user: user, main_work: main_work,
                                                                       seasons: seasons),
                   user_ratings: user_ratings_for(user, seasons))
  end

  # Cast members get the slug of their page, computed here so that the front links match the API lookup
  def self.credits_of(work, attribute)
    values = own_or_main_work(work, attribute)
    return values unless attribute == :cast_members

    values.map { |member| member.merge('slug' => PersonSlug.for(member['name'])) }
  end

  def self.own_or_main_work(work, attribute)
    work[attribute].presence || work.parent_work&.public_send(attribute) || []
  end

  def self.in_status_list?(work, options, slug)
    work_ids = options[:status_work_ids]&.fetch(slug)
    work_ids && [work.id, work.parent_work_id].any? { |id| work_ids.include?(id) }
  end
end
