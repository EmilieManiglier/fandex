# frozen_string_literal: true

module Api
  module V1
    # Terms controller
    class TermsController < ApiController
      def index
        term = Term.latest_version
        render json: term.present? ? TermSerializer.render(term, user: current_user) : {}
      end
    end
  end
end
