# frozen_string_literal: true

# Alert asked by a user on an upcoming work: they are told by email as soon as it is released, whatever their
# release email preference (see ReleaseNotifier). The alert is deleted once the email is sent.
class ReleaseAlert < ApplicationRecord
  # Alerts of works released longer ago are deleted, should their email never be sent (e.g. suspended user)
  RETENTION_DAYS = 30

  belongs_to :user
  belongs_to :work

  validates :work_id, uniqueness: { scope: :user_id }
  validate :work_must_be_upcoming, on: :create

  # @return [Integer] Number of alerts deleted
  def self.purge_expired(date: Date.current)
    where(work_id: Work.where(release_date: ...(date - RETENTION_DAYS)).select(:id)).delete_all
  end

  private

  def work_must_be_upcoming
    errors.add(:work, :not_upcoming) if work && !work.upcoming_release?
  end
end
