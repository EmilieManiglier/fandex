# frozen_string_literal: true

module Api
  module V1
    # Controller for managing work ratings
    class WorkRatingsController < ApiController
      before_action :require_authentication
      before_action :set_work

      def create
        rating = current_user.work_ratings.find_or_initialize_by(work: @work)
        status = rating.new_record? ? :created : :ok

        if rating.update(score: params.expect(:score))
          render_work(status: status)
        else
          render json: { errors: rating.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        create
      end

      def destroy
        current_user.work_ratings.find_by!(work: @work).destroy!
        render_work(status: :ok)
      end

      private

      def require_authentication
        render401 unless current_user
      end

      def set_work
        @work = Work.find_by!(slug: params.expect(:work_id))
      end

      def render_work(status:)
        render json: WorkSerializer.render(@work.reload, view: :show, current_user: current_user), status: status
      end
    end
  end
end
