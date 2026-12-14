# frozen_string_literal: true

FactoryBot.define do
  factory :list do
    sequence(:name) { |n| "My List #{n}" }
    sequence(:slug) { |n| "my-list-#{n}" }
    is_public { false }
    is_auto_list { false }
    user

    trait :public do
      is_public { true }
    end

    trait :favorites do
      name { 'Favoris' }
      slug { 'favorites' }
      is_auto_list { true }
    end

    trait :to_watch do
      name { 'À voir' }
      slug { 'to-watch' }
      is_auto_list { true }
    end

    trait :watched do
      name { 'Vu' }
      slug { 'watched' }
      is_auto_list { true }
    end
  end
end
