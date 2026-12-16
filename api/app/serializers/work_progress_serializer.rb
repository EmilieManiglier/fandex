# frozen_string_literal: true

# Serializer for the current user progression in a work.
# `total` and `percentage` stay null (instead of the global '' default) when the total is unknown.
class WorkProgressSerializer < ApplicationSerializer
  field :current_unit

  field :percentage, default: nil

  field :total, default: nil do |progress|
    WorkProgress.known_total_of(progress.work)
  end

  field :unit do |progress|
    progress.work.progress_unit
  end
end
