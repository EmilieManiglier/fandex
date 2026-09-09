# frozen_string_literal: true

# Model representing potential duplicate works in the system.
class WorkDuplicate < ApplicationRecord
  belongs_to :work
  belongs_to :duplicate_work, class_name: 'Work'

  enum :status, {
    pending: 'pending',
    resolved: 'resolved',
    dismissed: 'dismissed'
  }

  validates :work_id, uniqueness: { scope: :duplicate_work_id }
  validate :works_must_differ
  before_validation :order_work_ids

  def self.ransackable_attributes(_auth_object = nil)
    ['id', 'work_id', 'duplicate_work_id', 'status', 'reason', 'created_at', 'updated_at']
  end

  private

  def order_work_ids
    return if work_id.blank? || duplicate_work_id.blank? || work_id < duplicate_work_id

    self.work_id, self.duplicate_work_id = duplicate_work_id, work_id
  end

  def works_must_differ
    errors.add(:duplicate_work, 'must be different from the work') if work_id == duplicate_work_id
  end
end
