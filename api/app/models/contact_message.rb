# frozen_string_literal: true

# Message sent from the contact form of the front app to the Fandex contact mailbox. Not persisted.
class ContactMessage
  include ActiveModel::Model
  include ActiveModel::Attributes

  # media_request: the user did not find a work in the catalogue and asks for its addition
  SUBJECTS = ['media_request', 'bug', 'suggestion', 'other'].freeze

  attribute :name, :string
  attribute :email, :string
  attribute :subject, :string
  attribute :work_title, :string
  attribute :message, :string

  # The name is written in the mail headers (subject, reply to): no line break nor control character
  validates :name, presence: true, length: { maximum: 100 }, format: { without: /[[:cntrl:]]/ }
  validates :email, presence: true, length: { maximum: 255 }, format: { with: /\A[^@\s]+@([^@\s]+\.)+[^@\s]+\z/ }
  validates :subject, inclusion: { in: SUBJECTS }
  validates :work_title, presence: true, if: :media_request?
  validates :work_title, length: { maximum: 200 }
  validates :message, presence: true, length: { minimum: 10, maximum: 5000 }

  def media_request?
    subject == 'media_request'
  end
end
