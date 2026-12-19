# frozen_string_literal: true

module Api
  module V1
    # Controller for the time the current user spent watching (or reading) works
    class WatchStatsController < ApiController
      before_action :require_authentication

      def show
        render json: UserWatchStats.call(user: current_user), status: :ok
      end

      private

      def require_authentication
        render401 unless current_user
      end
    end
  end
end
