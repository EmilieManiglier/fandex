# frozen_string_literal: true

FactoryBot.define do
  factory :excluded_work do
    source { 'tmdb_movie' }
    sequence(:external_id) { |n| 5000 + n }
    title { 'Excluded work' }
  end
end
