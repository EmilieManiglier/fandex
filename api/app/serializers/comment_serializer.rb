# frozen_string_literal: true

# Serializer for a work comment.
class CommentSerializer < ApplicationSerializer
  identifier :id

  fields :content,
         :created_at,
         :spoiler,
         :updated_at,
         :visibility

  # Taken back from the community by the moderation: it can no longer be published
  field :moderated, &:moderated_at?

  # Written by the signed in user, given as the current_user option
  field(:own) { |comment, options| options[:current_user].present? && comment.user_id == options[:current_user].id }

  association :user, name: :author, blueprint: UserSerializer
end
