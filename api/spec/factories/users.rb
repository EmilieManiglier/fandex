# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    firstname { 'John' }
    lastname { 'Doe' }
    sequence(:username) { |n| "John_Doe_#{n}" }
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

    # Signed up, but the email is not confirmed yet: the confirmation code is sent on creation
    trait :unconfirmed do
      confirmed_at { nil }
    end

    # Suspended by an admin: cannot sign in until an admin reactivates the account
    trait :suspended do
      suspended_at { Time.current }
    end
  end
end
