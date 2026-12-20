# frozen_string_literal: true

FactoryBot.define do
  factory :term do
    effective_at { Time.zone.now }
    sequence(:version) { |n| 1000 + n }
    document { Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/blank.pdf'), 'application/pdf') }
  end
end
