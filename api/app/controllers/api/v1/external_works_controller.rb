# frozen_string_literal: true

module Api
  module V1
    # Searches works on the external APIs (TMDB, AniList) to prefill the admin work form
    class ExternalWorksController < ApiController
      MIN_QUERY_LENGTH = 2

      before_action :require_admin

      rescue_from ExternalWorkSearch::SearchError do
        render json: { errors: ['Le service de recherche externe est indisponible.'] }, status: :bad_gateway
      end

      def index
        unless ExternalWorkSearch::WORK_TYPES.include?(params[:work_type].to_s)
          return render json: { errors: ['Type de média invalide.'] }, status: :unprocessable_content
        end

        query = params[:query].to_s.strip
        return render json: { results: [] }, status: :ok if query.length < MIN_QUERY_LENGTH

        render json: { results: ExternalWorkSearch.call(query: query, work_type: params[:work_type]) }, status: :ok
      end

      private

      def require_admin
        render401 unless current_user&.admin?
      end
    end
  end
end
