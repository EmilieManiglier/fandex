# frozen_string_literal: true

module Api
  module V1
    # CsrfTokensController
    class CsrfTokensController < ApiController
      skip_before_action :authenticate_user!, only: :index

      def index; end
    end
  end
end
