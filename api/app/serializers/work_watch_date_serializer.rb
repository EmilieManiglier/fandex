# frozen_string_literal: true

# Serializer for the date on which the current user watched a work. Unknown month and day render null.
class WorkWatchDateSerializer < ApplicationSerializer
  field :year

  field :month, default: nil

  field :day, default: nil
end
