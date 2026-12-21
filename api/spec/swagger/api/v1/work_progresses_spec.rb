# frozen_string_literal: true

require 'swagger_helper'

WORK_PROGRESS_SCHEMA = {
  type: :object,
  properties: {
    current_unit: { type: :integer, description: 'Last episode watched or chapter read' },
    total: { type: :integer, nullable: true, description: 'Number of episodes or chapters, null when unknown' },
    unit: { type: :string, enum: ['episode', 'chapter'] },
    percentage: { type: :integer, nullable: true, description: 'Null when the total is unknown' }
  },
  required: ['current_unit', 'total', 'unit', 'percentage']
}.freeze

RSpec.describe 'api/v1/work_progresses', type: :request do
  let(:user) { create(:user) }
  let(:work) { create(:work, work_type: 'manga', chapter_count: 123) }
  let(:work_id) { work.slug }
  let(:existing_progress) { nil }

  before do
    sign_in(user)
    existing_progress
  end

  path '/api/v1/works/{work_id}/progress' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'

    put('create or update the current user progression in a work (series, animes, mangas and manhwas)') do
      tags 'Work progresses'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { current_unit: { type: :integer, description: 'Last episode watched or chapter read' } },
        required: ['current_unit']
      }

      let(:body) { { current_unit: 55 } }

      response(201, 'created') do
        schema WORK_PROGRESS_SCHEMA

        run_test!
      end

      response(200, 'updated') do
        schema WORK_PROGRESS_SCHEMA

        let(:existing_progress) { create(:work_progress, user: user, work: work, current_unit: 10) }

        run_test!
      end

      response(422, 'current unit above the number of chapters') do
        let(:body) { { current_unit: 124 } }

        run_test!
      end

      response(404, 'unknown work') do
        let(:work_id) { 'unknown' }

        run_test!
      end
    end

    delete('delete the current user progression in a work') do
      tags 'Work progresses'

      response(204, 'no content') do
        let(:existing_progress) { create(:work_progress, user: user, work: work) }

        run_test!
      end

      response(404, 'no progression') do
        run_test!
      end
    end
  end

  path '/api/v1/works/{work_id}/progress/complete_seasons' do
    parameter name: :work_id, in: :path, type: :string, description: 'Slug of a main work with seasons'

    let(:work) do
      create(:work, work_type: 'serie', episode_count: nil).tap do |main_work|
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 10)
      end
    end

    post('complete every season with a known number of episodes and add the main work to "Vu"') do
      tags 'Work progresses'
      produces 'application/json'

      response(200, 'successful, returns the refreshed work') do
        schema type: :object,
               properties: {
                 slug: { type: :string },
                 user_progress: {
                   type: :object,
                   properties: {
                     current_unit: { type: :integer },
                     completed_seasons: { type: :integer },
                     seasons_count: { type: :integer }
                   },
                   required: ['current_unit', 'completed_seasons', 'seasons_count']
                 }
               },
               required: ['slug', 'user_progress']

        run_test!
      end

      response(422, 'no season with a known number of episodes') do
        let(:work_id) do
          work.seasons.each { |season| season.update!(episode_count: nil) }
          work.slug
        end

        run_test!
      end

      response(404, 'unknown work') do
        let(:work_id) { 'unknown' }

        run_test!
      end
    end
  end
end
