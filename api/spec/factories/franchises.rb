# frozen_string_literal: true

FactoryBot.define do
  factory :franchise do
    sequence(:name) { |n| "Franchise #{n}" }
    sequence(:slug) { |n| "franchise-#{n}" }
    description { 'A franchise description.' }
    poster { 'https://example.com/poster.jpg' }
    banner { 'https://example.com/banner.jpg' }
  end
end
