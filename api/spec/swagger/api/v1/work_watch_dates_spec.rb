# frozen_string_literal: true

require 'swagger_helper'

WORK_WATCH_DATE_SCHEMA = {
  type: :object,
  properties: {
    year: { type: :integer },
    month: { type: :integer, nullable: true, description: 'Null when unknown' },
    day: { type: :integer, nullable: true, description: 'Null when unknown' }
  },
  required: ['year', 'month', 'day']
}.freeze

RSpec.describe 'api/v1/work_watch_dates', type: :request do
  # Nil for an anonymous request
  let(:current_user) { create(:user) }
  let(:work) { create(:work) }
  let(:work_id) { work.slug }
  let(:existing_watch_date) { nil }

  before do
    sign_in(current_user) if current_user
    existing_watch_date
  end

  path '/api/v1/works/{work_id}/watch_date' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'

    put('create or replace the date on which the current user watched or read a work') do
      tags 'Work watch dates'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: {
          year: { type: :integer },
          month: { type: :integer, nullable: true, description: 'Optional, 1 to 12' },
          day: { type: :integer, nullable: true, description: 'Optional, requires a month' }
        },
        required: ['year']
      }

      let(:body) { { year: 2020, month: 5 } }

      response(201, 'created') do
        schema WORK_WATCH_DATE_SCHEMA

        run_test!
      end

      response(200, 'updated') do
        schema WORK_WATCH_DATE_SCHEMA

        let(:existing_watch_date) { create(:work_watch_date, user: current_user, work: work) }

        run_test!
      end

      response(422, 'invalid date') do
        let(:body) { { year: 2021, month: 2, day: 29 } }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end

      response(404, 'unknown work') do
        let(:work_id) { 'unknown' }

        run_test!
      end
    end

    delete('delete the date on which the current user watched or read a work') do
      tags 'Work watch dates'

      response(204, 'no content') do
        let(:existing_watch_date) { create(:work_watch_date, user: current_user, work: work) }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end

      response(404, 'no watch date') do
        run_test!
      end
    end
  end
end
