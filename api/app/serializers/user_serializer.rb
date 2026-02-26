# frozen_string_literal: true

# User Serializer
class UserSerializer < ApplicationSerializer
  identifier :id

  fields :email,
         :firstname,
         :lastname,
         :status,
         :username
end
