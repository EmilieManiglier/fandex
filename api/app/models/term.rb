# frozen_string_literal: true

# Term model: a version of the terms of use, published as a PDF document
class Term < ApplicationRecord
  MAX_DOCUMENT_SIZE = 10.megabytes

  # Acceptances are the proof of consent: a version accepted by users cannot be deleted
  has_many :user_terms, dependent: :restrict_with_error
  has_many :users, through: :user_terms

  has_one_attached :document

  validates :effective_at, :version, :document, presence: true
  validates :version, uniqueness: true
  validate :document_content_type
  validate :document_size
  validate :unchanged_once_accepted, on: :update

  scope :effective_prior, ->(date) { where(effective_at: ..date).order(effective_at: :asc, version: :asc) }

  # Versions created before the PDF documents have nothing to accept: they are ignored
  def self.latest_version
    effective_prior(Time.current).joins(:document_attachment).last
  end

  def self.ransackable_attributes(_auth_object = nil)
    ['effective_at', 'version']
  end

  def document_url
    Rails.application.routes.url_helpers.rails_blob_url(document) if document.attached?
  end

  private

  def document_content_type
    return unless document.attached?

    errors.add(:document, 'doit être un PDF') unless document.content_type == 'application/pdf'
  end

  def document_size
    return unless document.attached?
    return if document.byte_size <= MAX_DOCUMENT_SIZE

    errors.add(:document, "doit faire moins de #{MAX_DOCUMENT_SIZE / 1.megabyte} Mo")
  end

  # Users accepted this document at this date: changing them would alter what they consented to
  def unchanged_once_accepted
    return unless user_terms_count.positive?
    return unless attachment_changes['document'] || will_save_change_to_effective_at? || will_save_change_to_version?

    errors.add(:base, 'Une version déjà acceptée ne peut plus être modifiée : créez une nouvelle version')
  end
end
