# frozen_string_literal: true

module Api
  module V1
    module Users
      # RegistrationsController
      class RegistrationsController < Devise::RegistrationsController
        include ApiConcern

        before_action :configure_permitted_parameters, if: :devise_controller?

        # Same response whether the email is registered or not, not to disclose registered emails:
        # the owner of an existing account is told by email instead (see User#handle_sign_up_attempt).
        # The new user is not signed in: they confirm their email first
        def create
          build_resource(sign_up_params)
          resource.validate
          resource.errors.add(:terms_accepted, :accepted) unless terms_accepted?
          email_taken = resource.errors.delete(:email, :taken).present?
          return render json: { errors: resource.errors }, status: :unprocessable_content if resource.errors.any?

          email_taken ? handle_registered_email : register
          head :created
        end

        # The password is asked again: a session left open on a shared device must not be enough to delete
        # the account and all its data
        def destroy
          current_password = params.dig(:user, :current_password)

          unless resource.valid_password?(current_password)
            resource.errors.add(:current_password, current_password.blank? ? :blank : :invalid)
            return render json: { errors: resource.errors }, status: :unprocessable_content
          end

          resource.close_account!
          sign_out(resource_name)
          head :no_content
        rescue ActiveRecord::RecordNotDestroyed
          resource.errors.add(:base, :account_not_deleted)
          render json: { errors: resource.errors }, status: :unprocessable_content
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
          return update_password(resource, params) if params[:password].present?

          params.delete(:current_password)
          resource.update_without_password(params)
        end

        private

        # The remember cookies hold a token derived from the password: changing it signs out the other devices,
        # the current one is remembered again if it was
        def update_password(resource, params)
          remembered = remember_me_is_active?(resource)
          updated = resource.update_with_password(params)
          remember_me(resource) if updated && remembered
          updated
        end

        # The terms in effect, if any, must be accepted explicitly
        def terms_accepted?
          latest_term.nil? || resource.terms_accepted
        end

        # Read once, so that the version accepted is the one checked
        def latest_term
          @latest_term ||= Term.latest_version
        end

        # No terms may be in effect yet: the user then signs up without accepting any
        def register
          latest_term&.then { resource.terms << it }
          resource.save!
        rescue ActiveRecord::RecordNotUnique
          # Signed up concurrently with the same email
          handle_registered_email
        end

        def handle_registered_email
          User.find_for_authentication(email: resource.email)&.handle_sign_up_attempt
        end

        def sign_up_attributes
          [
            :email,
            :username,
            :terms_accepted
          ]
        end

        def account_update_attributes
          [
            :firstname,
            :lastname,
            :show_real_name,
            :release_email_notifications,
            :username,
            :email,
            :avatar_image,
            # Scalar too, so that sending null removes the DiceBear avatar
            :avatar_options,
            { avatar_options: User::AVATAR_OPTION_KEYS },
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
