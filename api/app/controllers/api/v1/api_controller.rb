# frozen_string_literal: true

module Api
  module V1
    # Main API app
    class ApiController < ActionController::API
      include ApiConcern

      before_action :authenticate_user!
    end
  end
end
