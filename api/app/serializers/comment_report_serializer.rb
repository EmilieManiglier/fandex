# frozen_string_literal: true

# Serializer for a comment report, as seen by its author.
class CommentReportSerializer < ApplicationSerializer
  identifier :id

  fields :created_at,
         :message,
         :reason,
         :status
end
