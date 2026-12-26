# frozen_string_literal: true

FactoryBot.define do
  factory :work_watch_count do
    count { 2 }
    user
    work
  end
end
