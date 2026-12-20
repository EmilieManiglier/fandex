# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/users', type: :request do
  let(:current_user) { create(:user) }
  let(:user) { { user: { current_password: 'password' } } }

  before { sign_in(current_user) if current_user }

  path '/api/v1/users' do
    delete('delete the account of the current user and all its data, after checking their password') do
      tags 'Users'
      consumes 'application/json'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: { current_password: { type: :string } },
            required: ['current_password']
          }
        }
      }

      response(204, 'account deleted') do
        run_test!
      end

      response(422, 'wrong password') do
        let(:user) { { user: { current_password: 'wrong' } } }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end
    end
  end
end
