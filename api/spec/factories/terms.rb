# frozen_string_literal: true

FactoryBot.define do
  factory :term do
    effective_at { Time.zone.now }
    version { 1 }
    document { Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/blank.pdf'), 'application/pdf') }
  end
end
