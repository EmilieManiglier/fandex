# frozen_string_literal: true

# Serializer for Work model
class WorkSerializer < ApplicationSerializer
  identifier :slug

    fields :alternative_titles,
          :id,
          :chapter_count,
          :global_rating,
          :episode_count,
          :original_language,
          :parent_work_id,
          :release_date,
          :release_year,
          :season_number,
          :slug,
          :title,
          :status,
          :work_type

  field :synopsis do |work|
    work.synopsis&.body&.to_trix_html
  end

  field :poster, &:poster_url

  field :banner, &:banner_url

  field :genres do |work|
    work.genres.map do |genre|
      {
        id: genre.id,
        name: genre.name,
        slug: genre.slug
      }
    end
  end

  view :show do
    field :user_rating do |work, options|
      options[:current_user]&.work_ratings&.find_by(work: work)&.score
    end

    field :user_progress, default: nil do |work, options|
      progress = options[:current_user]&.work_progresses&.find_by(work: work) if work.trackable_progress?
      progress && WorkProgressSerializer.render_as_hash(progress)
    end

    field :seasons do |work|
      WorkSerializer.render_as_json(work.season_group.seasons.with_serialized_associations.order(:season_number))
    end

    field :parent_work do |work|
      next nil unless work.parent_work

      WorkSerializer.render_as_json(work.parent_work)
    end

    # Seasons display the franchise of their main work. `inherited` keeps its id out of the season edit form,
    # since a season cannot have a franchise of its own.
    field :franchise do |work|
      franchise = work.resolved_franchise
      next nil unless franchise

      {
        id: franchise.id,
        name: franchise.name,
        slug: franchise.slug,
        inherited: work.franchise_id.nil?,
        works: WorkSerializer.render_as_json(
          franchise.works.where.not(id: work.season_group.id).with_serialized_associations.order(:release_date)
        )
      }
    end
  end
end
