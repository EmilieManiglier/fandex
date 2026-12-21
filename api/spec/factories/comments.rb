# frozen_string_literal: true

FactoryBot.define do
  factory :comment do
    content { 'A personal note about this work.' }
    user
    work

    trait :published do
      visibility { 'public' }
    end
  end
end
