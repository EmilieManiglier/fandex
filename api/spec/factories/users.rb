# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    firstname { 'John' }
    lastname { 'Doe' }
    username { "#{firstname}_#{lastname}" }
    sequence(:email) { |n| "people#{n}@mail.com" }
    password { 'password' }
    password_confirmation { 'password' }
    confirmed_at { DateTime.now }

    after(:create) do |user|
      user.terms << create(:term)
    end

    trait :admin do
      admin { true }
    end
  end
end
