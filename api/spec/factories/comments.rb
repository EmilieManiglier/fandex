# frozen_string_literal: true

FactoryBot.define do
  factory :comment do
    content { 'A personal note about this work.' }
    user
    work
  end
end
