# frozen_string_literal: true

require 'swagger_helper'

WATCH_STATS_TYPE_SCHEMA = {
  type: :object,
  properties: {
    minutes: { type: :integer, description: 'Time spent on the works of this type, estimates included' },
    estimated_minutes: {
      type: :integer,
      description: 'Part of the time estimated, from the runtime of the main work or the standard runtime'
    },
    units_count: { type: :integer, description: 'Movies, episodes or chapters counted' },
    works_count: { type: :integer },
    uncounted_works_count: {
      type: :integer, description: 'Works with an unknown number of episodes or chapters, left out of the time'
    }
  },
  required: ['minutes', 'estimated_minutes', 'units_count', 'works_count', 'uncounted_works_count']
}.freeze

RSpec.describe 'api/v1/watch_stats', type: :request do
  # Nil for an anonymous request
  let(:current_user) { create(:user) }
  let(:watched_work) { nil }

  before do
    sign_in(current_user) if current_user
    watched_work
  end

  path '/api/v1/watch_stats' do
    get('time the current user spent watching or reading works, by work type') do
      tags 'Watch stats'
      produces 'application/json'

      response(200, 'successful') do
        schema type: :object,
               properties: {
                 total_minutes: { type: :integer },
                 estimated_minutes: { type: :integer, description: 'Part of the time estimated' },
                 by_type: {
                   type: :object,
                   properties: Work.work_types.keys.index_with { WATCH_STATS_TYPE_SCHEMA },
                   required: Work.work_types.keys
                 },
                 default_runtimes: {
                   type: :object,
                   description: 'Standard runtimes in minutes used for the estimates (movie, episode or chapter)',
                   properties: Work.work_types.keys.index_with { { type: :integer } },
                   required: Work.work_types.keys
                 }
               },
               required: ['total_minutes', 'estimated_minutes', 'by_type', 'default_runtimes']

        let(:watched_work) do
          watched_list = current_user.lists.find_by!(slug: List::WATCHED_SLUG)
          create(:list_work, list: watched_list, work: create(:work, work_type: 'movie', runtime: 95))
        end

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end
    end
  end
end
