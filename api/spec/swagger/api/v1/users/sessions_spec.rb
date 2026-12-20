# frozen_string_literal: true

require 'rails_helper'
require 'swagger_helper'

describe 'api/v1/users/sessions', type: :request do
  path '/api/v1/users/sign_in' do
    let(:existing_user) { create(:user) }

    post 'log in' do
      tags 'Users'
      consumes 'application/json'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              email: { type: :string },
              password: { type: :string }
            },
            required: ['email', 'password']
          }
        }
      }

      response(201, 'successful') do
        let(:user) { { user: { email: existing_user.email, password: existing_user.password } } }
        run_test!
      end

      response(401, 'unauthorized, with the `unconfirmed` reason when the email is not confirmed yet') do
        let(:unconfirmed_user) { create(:user, :unconfirmed) }
        let(:user) { { user: { email: unconfirmed_user.email, password: unconfirmed_user.password } } }
        run_test!
      end

      response(401, 'unauthorized, with the `suspended` reason when an admin suspended the account') do
        let(:suspended_user) { create(:user, :suspended) }
        let(:user) { { user: { email: suspended_user.email, password: suspended_user.password } } }
        run_test!
      end
    end
  end
end
