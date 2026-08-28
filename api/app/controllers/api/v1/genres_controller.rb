# frozen_string_literal: true

module Api
  module V1
    # GenresController
    class GenresController < ApiController
      def index
        genres = Genre.order(:name)
        view = current_user&.admin? ? :admin : :default
        render json: GenreSerializer.render(genres, view: view), status: :ok
      end
    end
  end
end
