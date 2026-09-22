# frozen_string_literal: true

module Api
  module V1
    # FranchisesController
    class FranchisesController < ApiController
      before_action :require_admin, only: [:create, :update, :destroy]
      before_action :set_franchise, only: [:show, :update, :destroy]

      def index
        franchises = Franchise.all
        franchises = franchises.where('name ILIKE ?', "%#{params[:search]}%") if params[:search].present?

        direction = params[:sort_order] == 'desc' ? :desc : :asc
        franchises = franchises.order(name: direction)

        pagy, franchises = pagy(franchises, limit: params[:limit] || 20, page: params[:page] || 1)

        render json: { franchises: franchises, meta: pagy_meta(pagy) }, status: :ok
      end

      def show
        return render404 unless @franchise

        render json: @franchise, status: :ok
      end

      def create
        franchise = Franchise.new(franchise_params)

        if franchise.save
          render json: franchise, status: :created
        else
          render json: { errors: franchise.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        return render404 unless @franchise

        if @franchise.update(franchise_params)
          render json: @franchise, status: :ok
        else
          render json: { errors: @franchise.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        return render404 unless @franchise

        if @franchise.destroy
          head :no_content
        else
          render json: { errors: @franchise.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def set_franchise
        @franchise = Franchise.find_by(slug: params[:id])
      end

      def require_admin
        render401 unless current_user&.admin?
      end

      def franchise_params
        params.permit(:name, :slug, :description, :poster, :banner)
      end
    end
  end
end
