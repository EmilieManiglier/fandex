# frozen_string_literal: true

module Api
  module V1
    # Controller for managing the current user progression in a work (last episode watched or chapter read)
    class WorkProgressesController < ApiController
      before_action :require_authentication
      before_action :set_work

      def update
        progress = WorkProgress.track(user: current_user, work: @work, current_unit: params.expect(:current_unit))

        if progress.errors.empty?
          status = progress.previously_new_record? ? :created : :ok
          render json: WorkProgressSerializer.render(progress), status: status
        else
          render json: { errors: progress.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        current_user.work_progresses.find_by!(work: @work).destroy!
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
