# frozen_string_literal: true

# A user's comment about a work: a private note, or published to the community.
class Comment < ApplicationRecord
  PUBLIC = 'public'
  PRIVATE = 'private'

  belongs_to :user
  belongs_to :work

  has_many :reports, class_name: 'CommentReport', dependent: :delete_all

  validates :content, presence: true, length: { maximum: 5_000 }
  validates :visibility, inclusion: { in: [PRIVATE, PUBLIC] }
  validate :moderated_comment_stays_private

  scope :published, -> { where(visibility: PUBLIC) }
  # The published comments, along with the private notes of the given user
  scope :visible_to, ->(user) { user ? published.or(where(user: user)) : published }

  # Filters of the back office comments index
  def self.ransackable_attributes(_auth_object = nil)
    ['content', 'created_at', 'moderated_at', 'spoiler', 'visibility']
  end

  def self.ransackable_associations(_auth_object = nil)
    ['user', 'work']
  end

  def published?
    visibility == PUBLIC
  end

  # Takes the comment back from the community after a report: its author keeps it as a private note,
  # and is told by email why, with the comment of the admin if any. Moderating it again sends nothing.
  def moderate!(reason:, comment: nil)
    # The lock keeps two admins moderating at once from telling the author twice
    moderated = with_lock do
      next false if moderated_at?

      # Without touching updated_at: the author did not edit the comment
      # rubocop:disable Rails/SkipsModelValidations
      update_columns(visibility: PRIVATE, moderated_at: Time.current)
      reports.pending.update_all(status: 'resolved', updated_at: Time.current)
      # rubocop:enable Rails/SkipsModelValidations
      true
    end
    send_moderation_notice(reason, comment) if moderated
  end

  # The content is rich text: its paragraphs and line breaks are kept as new lines
  # A plain String without HTML entities: the mail templates escape it once
  def plain_content
    text = ActionController::Base.helpers.strip_tags(content.gsub(%r{</(p|li|h\d|blockquote)>|<br\s*/?>}i, "\n"))
    CGI.unescapeHTML(text).strip
  end

  private

  # Plain values rather than the comment, which its author may delete before the mail is sent
  def send_moderation_notice(reason, comment)
    CommentMailer.with(
      email: user.email,
      username: user.username,
      work_title: work.title,
      work_slug: work.slug,
      content: plain_content,
      reason: reason,
      comment: comment.to_s.strip.truncate(User::ADMIN_COMMENT_MAX_LENGTH).presence
    ).moderated.deliver_later
  end

  def moderated_comment_stays_private
    errors.add(:visibility, 'cannot be public once moderated') if moderated_at? && published?
  end
end
