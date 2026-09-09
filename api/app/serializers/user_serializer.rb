# frozen_string_literal: true

# User Serializer
class UserSerializer < ApplicationSerializer
  fields :admin,
        :email,
        :firstname,
        :lastname,
        :username

  field :avatar, &:avatar_url
end
