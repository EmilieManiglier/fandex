# frozen_string_literal: true

module Api
  module V1
    # Release alert of the current user on an upcoming work: an email is sent as soon as it is released
    class ReleaseAlertsController < ApiController
      before_action :require_authentication
      before_action :set_work

      def update
        alert = current_user.release_alerts.find_or_initialize_by(work: @work)
        return head :no_content if alert.persisted?

        if alert.save
          head :no_content
        else
          render json: { errors: alert.errors.full_messages }, status: :unprocessable_content
        end
      rescue ActiveRecord::RecordNotUnique
        # Asked twice at the same time: the other request created it
        head :no_content
      end

      def destroy
        current_user.release_alerts.find_by!(work: @work).destroy!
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
