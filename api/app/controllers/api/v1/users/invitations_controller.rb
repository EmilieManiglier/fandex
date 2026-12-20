# frozen_string_literal: true

module Api
  module V1
    module Users
      # InvitationsController
      class InvitationsController < Devise::InvitationsController
        include ApiConcern

        # Checked before Devise accepts the invitation, which saves the user
        before_action :require_terms_acceptance, only: :update

        def update
          super do |resource|
            # Accept last version of term, if any is in effect
            Term.latest_version&.then { resource.terms << it }

            return render json: { status: 'invitation_accepted' } if resource.errors.empty?

            return render422(resource.errors)
          end
        end

        protected

        # The terms in effect, if any, must be accepted explicitly, as on sign up
        def require_terms_acceptance
          return if Term.latest_version.nil?
          return if ActiveModel::Type::Boolean.new.cast(params.dig(:user, :terms_accepted))

          render422({ terms_accepted: [I18n.t('errors.messages.accepted')] })
        end

        def update_resource_params
          devise_parameter_sanitizer.permit(:accept_invitation, keys: [
                                              :invitation_token,
                                              :firstname,
                                              :lastname,
                                              :password,
                                              :password_confirmation
                                            ])
          super
        end
      end
    end
  end
end
