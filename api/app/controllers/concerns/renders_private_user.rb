# frozen_string_literal: true

# Devise renders the signed in or signed up user with `to_json`, which only holds the public fields
# (see User#to_json): the user themselves gets their private fields (email, preferences...)
module RendersPrivateUser
  extend ActiveSupport::Concern

  private

  def respond_with(resource, *args)
    return super unless action_name == 'create' && resource.is_a?(User) && resource.persisted? && resource.errors.empty?

    render json: UserSerializer.render(resource, view: :private), status: :created
  end
end
