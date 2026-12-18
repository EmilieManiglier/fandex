# frozen_string_literal: true

require 'rails_helper'
require 'swagger_helper'

describe 'api/v1/users/sign_up', type: :request do
  before { create(:term) }

  path '/api/v1/users/sign_up' do
    post 'sign up' do
      tags 'Users'
      consumes 'application/json'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              email: { type: :string },
              username: { type: :string },
              password: { type: :string },
              password_confirmation: { type: :string }
            },
            required: ['email', 'username', 'password', 'password_confirmation']
          }
        }
      }

      response(201, 'successful') do
        let(:user) do
          {
            user: {
              email: 'new_user@fandex.fr', username: 'new_user', password: 'password',
              password_confirmation: 'password'
            }
          }
        end

        run_test!
      end
    end
  end
end
