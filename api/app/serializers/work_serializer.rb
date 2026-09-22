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
      SeasonSerializer.render_as_json(work.seasons.order(:number))
    end

    field :franchise do |work|
      next nil unless work.franchise

      {
        id: work.franchise.id,
        name: work.franchise.name,
        slug: work.franchise.slug,
        works: WorkSerializer.render_as_json(
          work.franchise.works.where.not(id: work.id).includes(:genres).order(:release_date)
        )
      }
    end
  end
end
