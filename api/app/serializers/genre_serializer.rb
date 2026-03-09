# frozen_string_literal: true

# Serializer for Genre model
class GenreSerializer < ApplicationSerializer
  fields :name, :slug
end
