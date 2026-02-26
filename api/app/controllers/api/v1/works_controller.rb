# frozen_string_literal: true

module Api
  module V1
    # WorksController
    class WorksController < ApiController
      def index
        works = Work.includes(:genres, :work_genres).order(release_date: :desc)

        pagy, works = pagy(works, limit: params[:limit] || 20, page: params[:page] || 1)

        render json: {
          works: WorkSerializer.render_as_json(works),
          meta: pagy_meta(pagy)
        }, status: :ok
      end

      def show
        work = Work.find_by(slug: params[:id])

        return render404 unless work

        render json: WorkSerializer.render(work), status: :ok
      end
    end
  end
end
