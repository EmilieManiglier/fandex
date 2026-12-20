# frozen_string_literal: true

module Api
  module V1
    module Users
      # InvitationsController
      class InvitationsController < Devise::InvitationsController
        include ApiConcern

        def update
          super do |resource|
            # Accept last version of term, if any is in effect
            Term.latest_version&.then { resource.terms << it }

            return render json: { status: 'invitation_accepted' } if resource.errors.empty?

            return render422(resource.errors)
          end
        end

        protected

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
