# frozen_string_literal: true

# Serializer for a work comment.
class CommentSerializer < ApplicationSerializer
  identifier :id

  fields :content,
        :created_at,
        :updated_at,
        :visibility

  association :user, name: :author, blueprint: UserSerializer
end
