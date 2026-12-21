# frozen_string_literal: true

FactoryBot.define do
  factory :comment_report do
    comment factory: [:comment, :published]
    user
    reason { 'offensive' }
  end
end
