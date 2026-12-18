# frozen_string_literal: true

module Api
  module V1
    module Users
      # Email confirmation with the code sent by email (see ConfirmableByCode): on sign up the user is found
      # by their email, while a signed in user confirms the new email they chose on their profile
      class ConfirmationsController < Devise::ConfirmationsController
        include ApiConcern

        # Sends a new code. Same response whether the email is registered or not, not to disclose registered emails
        def create
          find_user&.resend_confirmation_code

          head :accepted
        end

        # Confirms the email, then signs the user in so that they can carry on with their registration
        def update
          user = find_user
          return render422(invalid_code_messages) unless user

          confirmed = user.confirm_by_code(confirmation_params[:confirmation_code])
          return render422(user.errors.full_messages) unless confirmed

          sign_in(user)
          render json: UserSerializer.render(user, view: :private), status: :ok
        end

        # Cancels the email change of the signed in user
        def destroy
          return render401 unless current_user

          current_user.cancel_email_change
          head :no_content
        end

        private

        # An unknown email gets the same error as a wrong code, not to disclose registered emails
        def invalid_code_messages
          errors = ActiveModel::Errors.new(User.new)
          errors.add(:confirmation_code, :invalid)
          errors.full_messages
        end

        # The email is optional for a signed in user
        def confirmation_params
          params.fetch(:user, {}).permit(:email, :confirmation_code)
        end

        # Visitors only confirm their sign up: an email change is confirmed by the signed in user only,
        # otherwise anyone knowing the email could try codes and sign in to the account.
        # Applies the Devise email normalization (case and spaces)
        def find_user
          return current_user if current_user

          email = confirmation_params[:email]
          return if email.blank?

          User.find_for_authentication(email: email).then { |user| user unless user&.confirmed? }
        end
      end
    end
  end
end
