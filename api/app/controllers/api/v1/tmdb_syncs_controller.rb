# frozen_string_literal: true

module Api
  module V1
    # Controller for handling TMDB manual synchronization requests
    class TmdbSyncsController < ApiController
      before_action :require_admin

      rescue_from TmdbWorkflowDispatch::ConfigurationError do
        render json: { errors: ['La synchronisation GitHub Actions n’est pas configurée.'] },
               status: :service_unavailable
      end

      rescue_from TmdbWorkflowDispatch::DispatchError do
        render json: { errors: ['Impossible de lancer la synchronisation sur GitHub Actions.'] },
               status: :bad_gateway
      end

      MEDIA_TYPES = ['movie', 'serie', 'anime'].freeze

      def create
        media_types = Array(params[:media_types]).map(&:to_s).uniq
        pages = params[:pages].to_s

        unless media_types.present? && (media_types - MEDIA_TYPES).empty?
          return render json: { errors: ['Sélectionnez au moins un type de média valide.'] },
                        status: :unprocessable_content
        end

        unless pages.match?(/\A[1-9]\d*\z/) && pages.to_i <= WorkImporter::MAX_TMDB_PAGES
          error = "Le nombre de pages doit être compris entre 1 et #{WorkImporter::MAX_TMDB_PAGES}."
          return render json: { errors: [error] },
                        status: :unprocessable_content
        end

        full_sync = ActiveModel::Type::Boolean.new.cast(params[:full_sync])
        minimum_release_date = params[:minimum_release_date].presence || TmdbSyncJob::MINIMUM_RELEASE_DATE
        unless valid_iso_date?(minimum_release_date)
          return render json: { errors: ['La date minimale doit être une date valide au format AAAA-MM-JJ.'] },
                        status: :unprocessable_content
        end

        TmdbWorkflowDispatch.call(
          media_types: media_types,
          full_sync: full_sync,
          pages: pages.to_i,
          minimum_release_date: minimum_release_date
        )

        render json: { message: 'Demande de synchronisation acceptée.' }, status: :accepted
      end

      private

      def require_admin
        render401 unless current_user&.admin?
      end

      def valid_iso_date?(value)
        Date.iso8601(value).iso8601 == value
      rescue Date::Error
        false
      end
    end
  end
end
