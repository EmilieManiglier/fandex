# frozen_string_literal: true

FactoryBot.define do
  factory :release_alert do
    user
    work factory: :work, status: 'upcoming', release_date: 1.month.from_now.to_date
  end
end
