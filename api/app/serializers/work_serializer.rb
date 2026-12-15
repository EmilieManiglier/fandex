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

    field :seasons do |work|
      WorkSerializer.render_as_json(work.season_group.seasons.with_serialized_associations.order(:season_number))
    end

    field :parent_work do |work|
      next nil unless work.parent_work

      WorkSerializer.render_as_json(work.parent_work)
    end

    field :franchise do |work|
      next nil unless work.franchise

      {
        id: work.franchise.id,
        name: work.franchise.name,
        slug: work.franchise.slug,
        works: WorkSerializer.render_as_json(
          work.franchise.works.where.not(id: work.id).with_serialized_associations.order(:release_date)
        )
      }
    end
  end
end
