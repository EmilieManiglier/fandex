# frozen_string_literal: true

module Api
  module V1
    # Notifications of the current user, e.g. the releases of the works of their lists
    class NotificationsController < ApiController
      before_action :require_authentication

      # Unread notifications only: a notification is hidden once read
      def index
        notifications = current_user.notifications
                                    .unread
                                    .latest_first
                                    .limit(Notification::RECENT_LIMIT)
                                    .includes(work: Notification::WORK_INCLUDES)

        render json: {
          notifications: NotificationSerializer.render_as_hash(notifications),
          unread_count: current_user.notifications.unread.count
        }, status: :ok
      end

      def update
        notification = current_user.notifications.includes(work: Notification::WORK_INCLUDES).find(params.expect(:id))
        notification.mark_as_read!

        render json: NotificationSerializer.render(notification), status: :ok
      end

      def read_all
        current_user.notifications.unread.update_all(read_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
        head :no_content
      end

      private

      def require_authentication
        render401 unless current_user
      end
    end
  end
end
