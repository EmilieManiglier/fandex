# frozen_string_literal: true

FactoryBot.define do
  factory :term do
    effective_at { Time.zone.now }
    version { 1 }
  end
end
