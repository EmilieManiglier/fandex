# frozen_string_literal: true

# Serializer for List model
# Views relying on works expect them to be preloaded and passed as options to avoid N+1 queries.
class ListSerializer < ApplicationSerializer
  identifier :slug

  fields :created_at,
         :description,
         :name,
         :slug,
         :is_public,
         :is_auto_list,
         :exclusive_list_slug

  field :works_count, &:list_works_count
  field :has_default_name, &:default_name?

  view :with_work_slugs do
    field :work_slugs do |list, options|
      options.fetch(:work_slugs_by_list, {}).fetch(list.id, [])
    end
  end

  view :with_preview do
    field :works do |list, options|
      WorkSerializer.render_as_json(options.fetch(:preview_works_by_list, {}).fetch(list.id, []))
    end
  end
end
