# frozen_string_literal: true

require 'rails_helper'
require 'swagger_helper'

describe 'api/v1/users/confirmations', type: :request do
  path '/api/v1/users/confirmation' do
    let(:unconfirmed_user) { create(:user, :unconfirmed) }

    post 'send a new confirmation code' do
      tags 'Users'
      description 'Always returns 202, whether the email is registered or not, not to disclose registered emails'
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

      response(202, 'accepted') do
        let(:user) { { user: { email: unconfirmed_user.email } } }
        run_test!
      end
    end

    put 'confirm the email with the code' do
      tags 'Users'
      description 'Confirms the email with the code sent by email, then signs the user in. ' \
                  'A signed in user confirms the new email chosen on their profile: the email is then optional'
      consumes 'application/json'
      parameter name: :user, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              email: { type: :string },
              confirmation_code: { type: :string, example: '123456' }
            },
            required: ['email', 'confirmation_code']
          }
        }
      }

      response(200, 'successful') do
        # The email is read first: the user is created, and their code sent, before the code is read
        let(:user) { { user: { email: unconfirmed_user.email, confirmation_code: last_confirmation_code } } }

        run_test!
      end

      response(422, 'unprocessable entity') do
        let(:user) { { user: { email: unconfirmed_user.email, confirmation_code: 'wrong' } } }
        run_test!
      end

      response(422, 'unprocessable entity, without the email of an unconfirmed user') do
        let(:user) { { email: unconfirmed_user.email } }
        run_test!
      end
    end

    delete 'cancel the email change of the signed in user' do
      tags 'Users'

      response(204, 'no content') do
        let(:existing_user) { create(:user) }

        before do
          existing_user.update!(email: 'new.email@fandex.fr')
          sign_in(existing_user)
        end

        run_test!
      end

      response(401, 'unauthorized') do
        run_test!
      end
    end
  end
end
