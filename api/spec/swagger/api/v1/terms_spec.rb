# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/terms', type: :request do
  let(:user) { create(:user) }
  let(:term) { create(:term) }

  before { sign_in(user) }

  path '/api/v1/terms' do
    get('last terms version') do
      tags 'Terms'

      response(200, 'successful') do
        schema '$ref' => '#/components/schemas/term'
        after do |example|
          example.metadata[:response][:content] = {
            'application/json' => {
              example: JSON.parse(response.body, symbolize_names: true)
            }
          }
        end

        run_test!
      end
    end
  end
end
