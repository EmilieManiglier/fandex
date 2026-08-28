# frozen_string_literal: true

module Api
  module V1
    # WorksController
    class WorksController < ApiController
      def index
        works = filtered_works

        pagy, works = pagy(works, limit: params[:limit] || 20, page: params[:page] || 1)

        render json: {
          works: WorkSerializer.render_as_json(works),
          meta: pagy_meta(pagy)
        }, status: :ok
      end

      def show
        work = Work.includes(:genres, franchise: { works: :genres }).find_by!(slug: params[:id])

        return render404 unless work

        render json: WorkSerializer.render(work, view: :show), status: :ok
      end

      private

      def work_params
        normalize_array_params!
        params.permit(
          :work_type,
          :with_poster,
          :with_release_date,
          :with_top_rating,
          :with_synopsis,
          :latest,
          :search,
          :page,
          :limit,
          :format,
          :status,
          :rating,
          genres: [],
          countries: []
        )
      end

      def normalize_array_params!
        [:genres, :countries].each do |key|
          params[key] = Array.wrap(params[key]) if params[key].present?
        end
      end

      def apply_filters(works)
        works = works.by_work_type(work_params[:work_type]) if work_params[:work_type].present?
        works = works.search(work_params[:search]) if work_params[:search].present?

        Work::FILTERABLE_ATTRIBUTES.each do |param_key, scope_name|
          works = works.public_send(scope_name, work_params[param_key]) if work_params[param_key].present?
        end

        Work::FILTERABLE_SCOPES.each do |param_key, scope_name|
          works = works.public_send(scope_name) if work_params[param_key].present?
        end

        works
      end

      def filtered_works
        order = { release_date: :desc }
        if work_params[:rating].present?
          direction = work_params[:rating] == 'asc' ? :asc : :desc
          order = { global_rating: direction }
        elsif work_params[:with_top_rating].present?
          order = { global_rating: :desc }
        end

        Work.includes(:genres, :work_genres, :poster_image_attachment, :banner_image_attachment)
            .then { |scope| apply_filters(scope) }
            .order(order)
            .distinct
      end
    end
  end
end
