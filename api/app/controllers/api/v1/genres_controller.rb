# frozen_string_literal: true

module Api
  module V1
    # GenresController
    class GenresController < ApiController
      def index
        genres = Genre.order(:name)
        render json: GenreSerializer.render(genres), status: :ok
      end
    end
  end
end
