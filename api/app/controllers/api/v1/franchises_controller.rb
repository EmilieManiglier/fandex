# frozen_string_literal: true

module Api
  module V1
    # FranchisesController
    class FranchisesController < ApiController
      def index
        franchises = Franchise.all
        render json: franchises, status: :ok
      end

      def show
        franchise = Franchise.find_by(slug: params[:id])
        if franchise
          render json: franchise, status: :ok
        else
          render json: { error: 'Franchise not found' }, status: :not_found
        end
      end
    end
  end
end
