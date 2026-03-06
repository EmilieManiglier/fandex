# frozen_string_literal: true

# Serializer for Season model
class SeasonSerializer < ApplicationSerializer
  identifier :id

  fields :number,
         :title,
         :synopsis,
         :poster,
         :aired_at,
         :episode_count,
         :is_default
end
