# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/work_ratings', type: :request do
  let(:user) { create(:user) }
  let(:work) { create(:work) }
  let(:work_id) { work.slug }

  before { sign_in(user) }

  path '/api/v1/works/{work_id}/rating' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'

    post('create or update the current user rating of a work') do
      tags 'Work ratings'
      description 'A main work with seasons is rated season by season: its user rating is the average of the ' \
                  'user season ratings.'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { score: { type: :number, minimum: 0, maximum: 10 } },
        required: ['score']
      }

      let(:body) { { score: 8.5 } }

      response(201, 'created') do
        schema type: :object,
               properties: { slug: { type: :string }, global_rating: { type: :number, nullable: true },
                             user_rating: { type: :number, nullable: true } },
               required: ['slug', 'global_rating', 'user_rating']

        run_test!
      end

      response(422, 'main work with seasons, rated season by season') do
        let(:work) { create(:work, seasons: [build(:work, season_number: 1)]) }

        run_test!
      end
    end
  end
end
