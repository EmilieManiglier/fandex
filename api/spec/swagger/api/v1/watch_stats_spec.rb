# frozen_string_literal: true

require 'swagger_helper'

WATCH_STATS_GROUP_PROPERTIES = {
  minutes: { type: :integer },
  estimated_minutes: { type: :integer },
  rewatch_minutes: { type: :integer },
  works_count: { type: :integer }
}.freeze

WATCH_STATS_TYPE_SCHEMA = {
  type: :object,
  properties: {
    minutes: { type: :integer, description: 'Time spent on the works of this type, estimates included' },
    estimated_minutes: {
      type: :integer,
      description: 'Part of the time estimated, from the runtime of the main work or the standard runtime'
    },
    rewatch_minutes: { type: :integer, description: 'Part of the time spent on viewings after the first one' },
    units_count: { type: :integer, description: 'Movies, episodes or chapters counted' },
    works_count: { type: :integer },
    uncounted_works: {
      type: :array,
      description: 'Works in the "Vu" list with an unknown number of episodes or chapters and no progression, ' \
                   'left out of the time',
      items: {
        type: :object,
        properties: {
          id: { type: :integer },
          title: { type: :string },
          slug: { type: :string },
          poster: { type: :string, nullable: true }
        },
        required: ['id', 'title', 'slug', 'poster']
      }
    },
    languages: {
      type: :array,
      description: 'Time by original language of the works, the most watched first',
      items: {
        type: :object,
        properties: { language: { type: :string, nullable: true }, **WATCH_STATS_GROUP_PROPERTIES },
        required: ['language', 'minutes', 'estimated_minutes', 'rewatch_minutes', 'works_count']
      }
    },
    genres: {
      type: :array,
      description: 'Time by genre, the most watched first: a work counts in each of its genres',
      items: {
        type: :object,
        properties: { slug: { type: :string }, name: { type: :string }, **WATCH_STATS_GROUP_PROPERTIES },
        required: ['slug', 'name', 'minutes', 'estimated_minutes', 'rewatch_minutes', 'works_count']
      }
    }
  },
  required: ['minutes', 'estimated_minutes', 'rewatch_minutes', 'units_count', 'works_count', 'uncounted_works',
             'languages', 'genres']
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
                 rewatch_minutes: { type: :integer, description: 'Part of the time spent on rewatches' },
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
               required: ['total_minutes', 'estimated_minutes', 'rewatch_minutes', 'by_type', 'default_runtimes']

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
