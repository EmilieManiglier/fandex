# frozen_string_literal: true

module Api
  module V1
    module Users
      # PasswordsController
      class PasswordsController < Devise::PasswordsController
        include ApiConcern

        protected

        def after_resetting_password_path_for(resource)
          if Devise.sign_in_after_reset_password
            after_sign_in_path_for(resource)
          elsif is_navigational_format?
            new_session_path(resource_name)
          end
        end
      end
    end
  end
end
