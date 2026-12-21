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
              release_email_notifications: {
                type: :boolean,
                description: 'Sends the releases of the listed works by email after a while without visit'
              },
              hidden_content: { '$ref' => '#/components/schemas/hidden_content' },
              avatar_options: {
                type: :object,
                nullable: true,
                description: 'DiceBear "initial-face" avatar, null to remove it. Replaces the uploaded avatar image',
                properties: {
                  eyes_variant: { type: :string, enum: User::AVATAR_EYES_VARIANTS },
                  background_color: { type: :string, pattern: '^[0-9a-fA-F]{6}$' }
                }
              }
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

      response(204, 'release emails turned off') do
        let(:user) { { user: { release_email_notifications: false } } }

        run_test!
      end

      response(204, 'DiceBear avatar chosen') do
        let(:user) { { user: { avatar_options: { eyes_variant: 'variant05', background_color: '0ea5e9' } } } }

        run_test!
      end
    end
  end
end
