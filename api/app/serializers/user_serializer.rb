# frozen_string_literal: true

# User Serializer
class UserSerializer < ApplicationSerializer
  fields :admin,
         :avatar,
         :email,
         :firstname,
         :lastname,
         :username
end
