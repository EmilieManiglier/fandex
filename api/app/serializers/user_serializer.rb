# frozen_string_literal: true

# User Serializer
class UserSerializer < ApplicationSerializer
  identifier :email

  fields :admin,
         :username
end
