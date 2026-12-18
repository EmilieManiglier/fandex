# frozen_string_literal: true

module Api
  module V1
    module Users
      # RegistrationsController
      class RegistrationsController < Devise::RegistrationsController
        include ApiConcern
        include RendersPrivateUser

        before_action :configure_permitted_parameters, if: :devise_controller?

        def create
          super do |resource|
            resource.terms << Term.latest_version
          end
        end

        def check_username
          username = params[:username].to_s.strip
          exists = User.exists?(username: username)

          render json: { available: !exists }
        end

        protected

        # We define permission to first_name, last_name, role ...
        # for the sign_up form in order to add users into our database
        def configure_permitted_parameters
          devise_parameter_sanitizer.permit(:sign_up, keys: sign_up_attributes)
          devise_parameter_sanitizer.permit(:account_update, keys: account_update_attributes)
        end

        # Only require the current password when the password itself is being changed
        def update_resource(resource, params)
          return resource.update_with_password(params) if params[:password].present?

          params.delete(:current_password)
          resource.update_without_password(params)
        end

        private

        def sign_up_attributes
          [
            :email,
            :username
          ]
        end

        def account_update_attributes
          [
            :firstname,
            :lastname,
            :show_real_name,
            :username,
            :email,
            :avatar_image,
            :current_password,
            :password,
            :password_confirmation,
            { hidden_content: Work.work_types.keys.index_with { [] } }
          ]
        end
      end
    end
  end
end
