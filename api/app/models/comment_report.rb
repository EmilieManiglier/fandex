# frozen_string_literal: true

# A report sent by a user about a published comment of someone else, reviewed in the back office.
class CommentReport < ApplicationRecord
  MESSAGE_MAX_LENGTH = 1_000

  belongs_to :comment
  belongs_to :user

  enum :reason, {
    spoiler: 'spoiler',
    offensive: 'offensive',
    harassment: 'harassment',
    spam: 'spam',
    other: 'other'
  }, validate: true

  enum :status, {
    pending: 'pending',
    resolved: 'resolved',
    dismissed: 'dismissed'
  }

  validates :message, length: { maximum: MESSAGE_MAX_LENGTH }
  validates :user_id, uniqueness: { scope: :comment_id }
  # Only when reporting: the comment may become private later, and the report must still be dismissible
  validate :comment_must_be_reportable, on: :create

  def self.ransackable_attributes(_auth_object = nil)
    ['id', 'reason', 'status', 'created_at']
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  private

  def comment_must_be_reportable
    return if comment.nil?

    errors.add(:comment, 'must be published') unless comment.published?
    errors.add(:comment, 'cannot be reported by its author') if comment.user == user
  end
end
