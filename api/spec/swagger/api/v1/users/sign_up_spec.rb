# frozen_string_literal: true

require 'rails_helper'
require 'swagger_helper'

describe 'api/v1/users/sign_up', type: :request do
  before { create(:term) }

  path '/api/v1/users/sign_up' do
    post 'sign up' do
      tags 'Users'
      description 'Returns 201 whether the email is registered or not, not to disclose registered emails: ' \
                  'the owner of an existing account is told by email. The user confirms their email before signing in'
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
              password_confirmation: { type: :string },
              terms_accepted: { type: :boolean, description: 'Required while terms are in effect' }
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
              password_confirmation: 'password', terms_accepted: true
            }
          }
        end

        run_test!
      end

      response(422, 'unprocessable entity, never because of the email being registered') do
        let(:user) do
          {
            user: {
              email: 'new_user@fandex.fr', username: 'x', password: 'password',
              password_confirmation: 'password', terms_accepted: true
            }
          }
        end

        run_test!
      end
    end
  end
end
