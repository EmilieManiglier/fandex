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

      # Completes every season of a main work and adds it to "Vu", then returns the refreshed work
      def complete_seasons
        unless @work.tracked_by_seasons?
          return render json: { errors: ['Work has no seasons'] }, status: :unprocessable_content
        end

        if WorkProgress.complete_seasons(user: current_user, work: @work).zero?
          return render json: { errors: ['No season has a known number of episodes'] },
                        status: :unprocessable_content
        end

        render json: WorkSerializer.render(@work.reload, view: :show, current_user: current_user), status: :ok
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_content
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
