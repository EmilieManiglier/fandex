# frozen_string_literal: true

# Serializer for Franchise model
class FranchiseSerializer < ApplicationSerializer
  identifier :slug

  fields :banner, :description, :id, :name, :poster, :works_count

  view :show do
    field :external_ids do |franchise|
      franchise.external_ids.map { |external_id| external_id.slice(:source, :external_id) }
    end

    # Main works only, with the lightweight payload of the search suggestions
    field :works do |franchise|
      WorkSuggestionSerializer.render_as_json(
        franchise.works.where(parent_work_id: nil).with_attached_poster_image
                 .order(Work.arel_table[:release_date].asc.nulls_last, :title)
      )
    end
  end
end
