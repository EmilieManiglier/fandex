# frozen_string_literal: true

require 'rails_helper'
require 'swagger_helper'

describe 'api/v1/users/passwords', type: :request do
  path '/api/v1/users/password' do
    let(:existing_user) { create(:user) }

    post 'send reset password token' do
      tags 'Users'
      description 'Always returns 201, whether the email is registered or not, not to disclose registered emails'
      consumes 'application/json'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              email: { type: :string }
            },
            required: ['email']
          }
        }
      }

      response(201, 'successful') do
        let(:user) { { user: { email: existing_user.email } } }
        run_test!
      end
    end

    put 'reset password' do
      tags 'Users'
      consumes 'application/json'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              reset_password_token: { type: :string },
              password: { type: :string },
              password_confirmation: { type: :string }
            },
            required: ['reset_password_token', 'password', 'password_confirmation']
          }
        }
      }

      response(204, 'no content') do
        let(:token) { existing_user.send_reset_password_instructions }
        let(:user) do
          {
            user: {
              reset_password_token: token,
              password: 'new_password',
              password_confirmation: 'new_password'
            }
          }
        end
        run_test!
      end

      response(422, 'unprocessable entity') do
        let(:token) { existing_user.send_reset_password_instructions }
        let(:user) do
          {
            user: {
              reset_password_token: token,
              password: 'new_password',
              password_confirmation: 'new_password_mismatch'
            }
          }
        end
        run_test!
      end
    end
  end
end
