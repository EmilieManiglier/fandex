# frozen_string_literal: true

FactoryBot.define do
  factory :notification do
    user
    work
    kind { 'release' }
    released_on { Date.current }

    trait :read do
      read_at { Time.current }
    end

    trait :emailed do
      emailed_at { Time.current }
    end
  end
end
