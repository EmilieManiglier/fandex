# frozen_string_literal: true

FactoryBot.define do
  factory :work do
    sequence(:title) { |n| "Work Title #{n}" }
    sequence(:slug) { |n| "work-title-#{n}" }
    work_type { 'movie' }
    release_date { '2024-01-01' }
    status { 'finished' }
    synopsis { 'This is a synopsis of the work.' }
    alternative_titles { ['Alternative Title 1', 'Alternative Title 2'] }
    banner { 'https://example.com/banner.jpg' }
    poster { 'https://example.com/poster.jpg' }
  end
end
