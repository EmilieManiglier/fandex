# frozen_string_literal: true

module Api
  module V1
    # UserTermsController
    class UserTermsController < ApplicationController
      def create
        current_user.terms << Term.latest_version

        render json: { status: 'user_terms_accepted' }, status: :created
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: [e.message] }, status: :unprocessable_content
      end
    end
  end
end
