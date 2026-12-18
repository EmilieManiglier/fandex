# frozen_string_literal: true

# User Serializer. The default view is public (e.g. a comment author):
# the private view is only for the signed in user themselves
class UserSerializer < ApplicationSerializer
  fields :username

  field :avatar, &:avatar_url

  view :private do
    fields :admin,
           :created_at,
           :email,
           :firstname,
           :hidden_content,
           :lastname
  end
end
