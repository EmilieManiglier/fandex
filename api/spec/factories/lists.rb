# frozen_string_literal: true

FactoryBot.define do
  factory :list do
    sequence(:name) { |n| "My List #{n}" }
    sequence(:slug) { |n| "my-list-#{n}" }
    is_public { false }
    is_auto_list { false }
    association :user

    trait :public do
      is_public { true }
    end

    trait :favorites do
      name { 'Favoris' }
      slug { 'favorites' }
      is_auto_list { true }
    end
  end
end
