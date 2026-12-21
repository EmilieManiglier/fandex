# frozen_string_literal: true

# Tells the users about the works of their lists released recently: a season counts for the users who listed
# its main work. Every user gets a notification on the site, and the users who have not visited it for a while
# (see User::INACTIVITY_DELAY) also get them by email, unless they turned the release emails off.
# Run daily (see the release-notifications GitHub workflow): running it again sends nothing twice.
class ReleaseNotifier < ApplicationService
  # The releases of the previous days are caught up, should a run be missed
  CATCH_UP_DAYS = 3

  # @param date [Date] Day of the run
  def initialize(date: Date.current)
    super()
    @released_on = (date - CATCH_UP_DAYS)..date
  end

  # @return [Hash] Number of notifications created and of emails sent
  def call
    { notified: create_notifications, emailed: send_emails }
  end

  private

  def create_notifications
    now = Time.current
    rows = recipients.map do |user_id, work_id, released_on|
      { user_id: user_id, work_id: work_id, released_on: released_on, kind: Notification::RELEASE_KIND,
        created_at: now, updated_at: now }
    end
    return 0 if rows.empty?

    Notification.insert_all(rows, unique_by: [:user_id, :work_id, :kind]).length # rubocop:disable Rails/SkipsModelValidations
  end

  # [user id, released work id, release date] of every release in the lists of the confirmed active users.
  # A season released in the same days as its main work is left out for the users told about the main work
  # (e.g. the first season of a new series), but kept for the users who listed the season only.
  def recipients
    releases = listed_releases
    notified_works = releases.to_set { |user_id, work_id, _parent_work_id, _| [user_id, work_id] }

    releases.reject { |user_id, _work_id, parent_work_id, _| notified_works.include?([user_id, parent_work_id]) }
            .map { |user_id, work_id, _parent_work_id, released_on| [user_id, work_id, released_on] }
  end

  def listed_releases
    ListWork.joins(:list)
            .joins('INNER JOIN works released ON released.id = list_works.work_id ' \
                   'OR released.parent_work_id = list_works.work_id')
            .where(released: { release_date: @released_on })
            .where(lists: { user_id: User.not_suspended.where.not(confirmed_at: nil).select(:id) })
            .distinct
            .pluck('lists.user_id', 'released.id', 'released.parent_work_id', 'released.release_date')
  end

  def send_emails
    email_recipients.find_each.count { |user| send_email(user) }
  end

  def email_recipients
    User.not_suspended
        .where(release_email_notifications: true)
        .inactive_since(User::INACTIVITY_DELAY.ago)
        .where(id: pending_emails.select(:user_id))
  end

  # Read notifications are not sent: the user has visited the site since
  def pending_emails
    Notification.release.unread.not_emailed.where(released_on: @released_on)
  end

  def send_email(user)
    notifications = pending_emails.where(user: user)
                                  .includes(work: Notification::WORK_INCLUDES)
                                  .order(:released_on, :id).to_a
    ReleaseMailer.releases(user, notifications).deliver_now
    Notification.where(id: notifications.map(&:id)).update_all(emailed_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
    true
  rescue StandardError => e
    # One failing email must not keep the other users from being told: it is sent again on the next run
    Rails.logger.warn "[ReleaseNotifier] Email to user #{user.id} failed: #{e.message}"
    Sentry.capture_exception(e)
    false
  end
end
