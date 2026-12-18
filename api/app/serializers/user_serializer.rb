# frozen_string_literal: true

# User Serializer
class UserSerializer < ApplicationSerializer
  fields :admin,
         :created_at,
         :email,
         :firstname,
         :hidden_content,
         :lastname,
         :username

  field :avatar, &:avatar_url
end
