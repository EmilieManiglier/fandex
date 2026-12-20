# frozen_string_literal: true

module Api
  module V1
    # UserTermsController
    class UserTermsController < ApiController
      before_action :require_authentication

      def create
        term = Term.latest_version
        return render404 if term.nil?

        current_user.terms << term

        render json: { status: 'user_terms_accepted' }, status: :created
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
        # Already accepted, possibly by a concurrent request
        render json: { errors: [e.message] }, status: :unprocessable_content
      end

      private

      def require_authentication
        render401 unless current_user
      end
    end
  end
end
