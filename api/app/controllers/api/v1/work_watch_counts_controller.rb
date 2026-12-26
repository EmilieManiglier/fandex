# frozen_string_literal: true

module Api
  module V1
    # Controller for managing the number of times the current user watched (or read) a work. Only editable while
    # the work is in their watched list: elsewhere the count is kept as it was.
    class WorkWatchCountsController < ApiController
      before_action :require_authentication

      def update
        work = Work.find_by!(slug: params.expect(:work_id))
        return render404 unless ListWork.status_slug_for(user: current_user, work: work) == List::WATCHED_SLUG

        watch_count = WorkWatchCount.track(user: current_user, work: work, count: params.expect(:count))
        if watch_count.errors.empty?
          render json: { count: watch_count.count }, status: :ok
        else
          render json: { errors: watch_count.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def require_authentication
        render401 unless current_user
      end
    end
  end
end
