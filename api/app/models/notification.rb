# frozen_string_literal: true

# Notification of the release of a work from one of the lists of a user (see ReleaseNotifier).
# Shown on the site, and sent by email to the users who have not visited it for a while.
class Notification < ApplicationRecord
  RELEASE_KIND = 'release'
  # Unread notifications listed on the site, the latest first
  RECENT_LIMIT = 20
  # Older notifications are deleted, read or not. Longer than ReleaseNotifier::CATCH_UP_DAYS, so that a purged
  # release is never notified again
  RETENTION = 30.days
  # Loaded to display the notifications: a season is named and illustrated after its main work
  WORK_INCLUDES = [{ poster_image_attachment: :blob }, { parent_work: { poster_image_attachment: :blob } }].freeze

  belongs_to :user
  belongs_to :work

  enum :kind, { release: RELEASE_KIND }

  validates :released_on, presence: true
  validates :work_id, uniqueness: { scope: [:user_id, :kind] }

  scope :unread, -> { where(read_at: nil) }
  scope :not_emailed, -> { where(emailed_at: nil) }
  scope :latest_first, -> { order(created_at: :desc, id: :desc) }
  scope :expired, -> { where(created_at: ...RETENTION.ago) }

  # @return [Integer] Number of notifications deleted
  def self.purge_expired
    expired.delete_all
  end

  def read?
    read_at.present?
  end

  # A season without poster of its own shows the one of its main work
  def poster_url
    work.poster_url.presence || work.parent_work&.poster_url
  end

  def mark_as_read!
    update!(read_at: Time.current) unless read?
  end
end
