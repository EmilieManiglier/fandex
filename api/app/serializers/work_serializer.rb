# frozen_string_literal: true

# Serializer for Work model
class WorkSerializer < ApplicationSerializer
  identifier :slug

  fields :alternative_titles,
         :global_rating,
         :original_language,
         :title,
         :slug,
         :status,
         :release_date,
         :work_type

  field :synopsis do |work|
    work.synopsis&.body&.to_s
  end

  field :poster do |work|
    work.poster_url
  end

  field :banner do |work|
    work.banner_url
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

  view :show do
    field :seasons do |work|
      SeasonSerializer.render_as_json(work.seasons.order(:number))
    end

    field :franchise do |work|
      next nil unless work.franchise

      {
        name: work.franchise.name,
        slug: work.franchise.slug,
        works: WorkSerializer.render_as_json(
          work.franchise.works.where.not(id: work.id).includes(:genres).order(:release_date)
        )
      }
    end
  end
end
