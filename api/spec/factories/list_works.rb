# frozen_string_literal: true

FactoryBot.define do
  factory :list_work do
    association :list
    association :work
  end
end
