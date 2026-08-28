# frozen_string_literal: true

# Serializer for Genre model
class GenreSerializer < ApplicationSerializer
  fields :name, :slug

  view :admin do
    fields :id
  end
end
