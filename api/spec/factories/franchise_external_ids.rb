# frozen_string_literal: true

FactoryBot.define do
  factory :franchise_external_id do
    franchise
    source { 'tmdb' }
    sequence(:external_id) { |n| 1000 + n }
  end
end
