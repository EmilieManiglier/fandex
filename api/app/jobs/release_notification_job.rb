# frozen_string_literal: true

# Tells the users about the releases of the works of their lists (see ReleaseNotifier), then deletes the
# expired notifications
class ReleaseNotificationJob < ApplicationJob
  queue_as :notifications

  def perform
    results = ReleaseNotifier.call.merge(purged: Notification.purge_expired)

    Rails.logger.info "[ReleaseNotificationJob] #{results[:notified]} notification(s) created, " \
                      "#{results[:emailed]} email(s) sent, #{results[:purged]} expired notification(s) deleted"
    results
  end
end
