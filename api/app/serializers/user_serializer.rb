# frozen_string_literal: true

# User Serializer
class UserSerializer < ApplicationSerializer
  fields :admin,
         :email,
         :username
end
