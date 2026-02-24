# frozen_string_literal: true

FactoryBot.define do
  factory :admin_user do
    sequence(:email) { |n| "admin#{n}@mail.com" }
    password { 'password' }
    password_confirmation { 'password' }
  end
end
