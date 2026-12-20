# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/users/invitations', type: :request do
  let(:'X-CSRF-Token') { 'fake-token' } # rubocop:disable RSpec/VariableName
  let(:invited_user) do
    user = create(:user, skip_invitation: true)
    user.terms = []
    user.invite!
    user
  end

  path '/api/v1/users/invitations' do
    put('accept invitation') do
      tags 'Invitations'
      operationId 'acceptInvitation'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :user, in: :body, schema: { '$ref' => '#/components/schemas/accept_invitation' }
      response(200, 'successful') do
        let(:user) do
          {
            user: {
              firstname: 'firstname',
              lastname: 'lastname',
              invitation_token: invited_user.raw_invitation_token,
              password: 'password',
              password_confirmation: 'password',
              terms_accepted: true
            }
          }
        end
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
