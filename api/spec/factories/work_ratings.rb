# frozen_string_literal: true

FactoryBot.define do
  factory :work_rating do
    score { 7.5 }
    user
    work
  end
end
