# frozen_string_literal: true

# Serializer for List model
class ListSerializer < ApplicationSerializer
  identifier :slug

  fields :created_at,
        :description,
        :name,
        :slug,
        :is_public,
        :is_auto_list

  field :works_count, &:list_works_count

  view :with_work_slugs do
    field :work_slugs do |list|
      list.works.pluck(:slug)
    end
  end

  field :works do |list|
    WorkSerializer.render_as_json(list.works.includes(:genres))
  end
end
