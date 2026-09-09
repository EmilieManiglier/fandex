# frozen_string_literal: true

# Serializer for a work comment.
class CommentSerializer < ApplicationSerializer
  identifier :id

  fields :content, :visibility, :created_at, :updated_at
end
