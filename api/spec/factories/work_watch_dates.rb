# frozen_string_literal: true

FactoryBot.define do
  factory :work_watch_date do
    year { 2020 }
    user
    work
  end
end
