# frozen_string_literal: true

# Tells the users about the releases of the works they follow (see ReleaseNotifier), then deletes the expired
# notifications and release alerts
class ReleaseNotificationJob < ApplicationJob
  queue_as :notifications

  def perform
    results = ReleaseNotifier.call.merge(purged: Notification.purge_expired, purged_alerts: ReleaseAlert.purge_expired)

    Rails.logger.info "[ReleaseNotificationJob] #{results[:notified]} notification(s) created, " \
                      "#{results[:emailed]} email(s) sent, #{results[:purged]} expired notification(s) and " \
                      "#{results[:purged_alerts]} expired alert(s) deleted"
    results
  end
end
