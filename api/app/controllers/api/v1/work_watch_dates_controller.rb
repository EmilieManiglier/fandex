# frozen_string_literal: true

module Api
  module V1
    # Controller for managing the date on which the current user watched (or read) a work
    class WorkWatchDatesController < ApiController
      before_action :require_authentication
      before_action :set_work

      def update
        watch_date = WorkWatchDate.track(
          user: current_user, work: @work, year: params.expect(:year), month: params[:month], day: params[:day]
        )

        if watch_date.errors.empty?
          status = watch_date.previously_new_record? ? :created : :ok
          render json: WorkWatchDateSerializer.render(watch_date), status: status
        else
          render json: { errors: watch_date.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        current_user.work_watch_dates.find_by!(work: @work).destroy!
        head :no_content
      end

      private

      def require_authentication
        render401 unless current_user
      end

      def set_work
        @work = Work.find_by!(slug: params.expect(:work_id))
      end
    end
  end
end
