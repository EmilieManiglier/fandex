# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/user_terms', type: :request do
  let(:user) { create(:user) }
  let(:term) { create(:term) }

  before do
    sign_in(user)
    user.update(terms: [])
  end

  path '/api/v1/user_terms' do
    post('accept last terms version') do
      tags 'Terms'

      response(201, 'successful') do
        schema type: :object, properties: { status: { type: :string } }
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
