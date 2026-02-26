# frozen_string_literal: true

# Serializer for Work model
class WorkSerializer < ApplicationSerializer
  identifier :slug

  fields :banner,
         :alternative_titles,
         :global_rating,
         :original_language,
         :poster,
         :title,
         :slug,
         :status,
         :synopsis,
         :release_date,
         :work_type

  field :genres do |work|
    work.genres.map do |genre|
      {
        name: genre.name,
        slug: genre.slug
      }
    end
  end
end
