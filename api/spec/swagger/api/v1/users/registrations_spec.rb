# frozen_string_literal: true

require 'rails_helper'
require 'swagger_helper'

describe 'api/v1/users/profile', type: :request do
  path '/api/v1/users/profile' do
    let(:existing_user) { create(:user) }

    before { sign_in(existing_user) }

    put 'profile' do
      tags 'Users'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              firstname: { type: :string },
              lastname: { type: :string },
              signature_image: { type: :string },
              current_password: { type: :string },
              show_real_name: {
                type: :boolean, description: 'Publishes the firstname and lastname to the other users'
              },
              hidden_content: { '$ref' => '#/components/schemas/hidden_content' }
            }
          }
        }
      }

      let(:user) { { user: { firstname: 'Marc', lastname: 'Assin', current_password: 'password' } } }

      response(204, 'successful') do
        run_test!
      end

      response(204, 'hidden content updated') do
        let(:user) { { user: { hidden_content: { movie: ['ko'], manhwa: ['en', 'fr', 'ko', 'ja', 'other'] } } } }

        run_test!
      end
    end
  end
end
