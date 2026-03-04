# frozen_string_literal: true

module Api
  module V1
    # WorksController
    class WorksController < ApiController
      def index
        works = Work.includes(:genres, :work_genres)
        works = apply_filters(works)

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

      private

      def apply_filters(works)
        works = works.where(work_type: params[:work_type]) if params[:work_type].present?
        works = works.with_poster if params[:with_poster].present?
        works = works.with_release_date if params[:with_release_date].present?
        works = works.where.not(global_rating: nil).order(global_rating: :desc) if params[:with_top_rating].present?
        works = works.where.not(synopsis: [nil, '']) if params[:with_synopsis].present?
        works = works.order(release_date: :desc) if params[:latest].present? && !params[:with_top_rating].present?
        works
      end
    end
  end
end
