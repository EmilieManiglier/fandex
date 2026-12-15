# frozen_string_literal: true

FactoryBot.define do
  factory :work_progress do
    current_unit { 1 }
    user
    work factory: :work, work_type: 'serie', episode_count: 24
  end
end
