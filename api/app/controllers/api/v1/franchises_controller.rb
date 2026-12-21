# frozen_string_literal: true

module Api
  module V1
    # FranchisesController
    class FranchisesController < ApiController
      before_action :require_admin, only: [:create, :update, :destroy, :add_works, :remove_work, :merge]
      before_action :set_franchise, only: [:show, :update, :destroy, :add_works, :remove_work, :merge]

      # A work that cannot be saved (e.g. an invalid legacy work) cancels the whole works update
      rescue_from ActiveRecord::RecordInvalid do |error|
        render json: { errors: error.record.errors.full_messages }, status: :unprocessable_content
      end

      def index
        franchises = Franchise.all
        franchises = franchises.where('name ILIKE ?', "%#{params[:search]}%") if params[:search].present?

        direction = params[:sort_order] == 'desc' ? :desc : :asc
        franchises = franchises.order(name: direction)

        pagy, franchises = pagy(franchises, limit: params[:limit] || 20, page: [params[:page].to_i, 1].max)

        render json: { franchises: FranchiseSerializer.render_as_json(franchises), meta: pagy_meta(pagy) },
               status: :ok
      end

      def show
        return render404 unless @franchise

        render_franchise(@franchise)
      end

      def create
        franchise = Franchise.new(franchise_params)

        if franchise.save
          render_franchise(franchise, status: :created)
        else
          render json: { errors: franchise.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        return render404 unless @franchise

        if @franchise.update(franchise_params)
          render_franchise(@franchise)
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

      def add_works
        return render404 unless @franchise

        @franchise.attach_works!(Array.wrap(params[:work_ids]))
        render_franchise(@franchise.reload)
      end

      def remove_work
        return render404 unless @franchise

        work = @franchise.works.find_by(slug: params[:work_slug])
        return render404 unless work

        work.update!(franchise: nil)
        render_franchise(@franchise.reload)
      end

      # Moves the works of the source franchise into this one, then deletes the source franchise
      def merge
        return render404 unless @franchise

        source = Franchise.find_by(slug: params[:source_slug])
        return render404 unless source

        if source == @franchise
          return render json: { errors: ['Une franchise ne peut pas être fusionnée avec elle-même.'] },
                        status: :unprocessable_content
        end

        @franchise.absorb!(source)
        render_franchise(@franchise.reload)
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

      def render_franchise(franchise, status: :ok)
        render json: FranchiseSerializer.render(franchise, view: :show), status: status
      end
    end
  end
end
