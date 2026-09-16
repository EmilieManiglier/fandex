# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::RegistrationsController do
  include_context 'with authenticated user'

  describe '#POST /api/v1/users/sign_up' do
    let(:latest_term) { create(:term, version: '2', effective_at: Time.zone.now) }
    let(:username) { 'new_user' }

    before do
      sign_out(user)
      latest_term
      post '/api/v1/users/sign_up', params: {
        user: {
          email: 'new_user@fandex.fr',
          username: username,
          password: 'password',
          password_confirmation: 'password'
        }
      }
    end

    it 'associates the latest effective terms with the new user' do
      registered_user = User.find_by(username: username)

      expect(registered_user.terms).to include(latest_term)
    end
  end

  describe '#PUT /api/v1/users/profile' do
    before do
      request_format = params[:avatar_image].present? ? :multipart : :json
      put '/api/v1/users/profile', params: { user: params }, as: request_format
      user.reload
    end

    context 'with username updated' do
      let(:params) do
        {
          username: 'Updated username',
          current_password: 'password'
        }
      end

      it 'has no content status code' do
        expect(response).to be_no_content
      end

      it_behaves_like 'no_content status'

      it 'updates user information' do
        user.reload
        expect(user.username).to eq('Updated username')
      end
    end

    context 'with password updated' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'new_password',
          current_password: 'password'
        }
      end

      it_behaves_like 'no_content status'
    end

    context 'with password error' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'old_password',
          current_password: 'password'
        }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'has password error' do
        expect(json_response['errors']).to have_key('password_confirmation')
      end
    end

    context 'when current_password is not sent' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'new_password'
        }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'has password error' do
        expect(json_response['errors']).to have_key('current_password')
      end
    end

    context 'with profile information updated' do
      let(:params) do
        {
          firstname: 'Jane',
          lastname: 'Doe',
          email: 'jane.doe@fandex.fr'
        }
      end

      it_behaves_like 'no_content status'

      it 'updates the profile without requiring the current password' do
        expect(user.firstname).to eq('Jane')
        expect(user.lastname).to eq('Doe')
        expect(user.email).to eq('jane.doe@fandex.fr')
      end
    end

    context 'with avatar_image updated' do
      let(:params) do
        {
          avatar_image: fixture_file_upload('test_image.png', 'image/png')
        }
      end

      it_behaves_like 'no_content status'

      it 'attaches the avatar image' do
        expect(user.avatar_image).to be_attached
      end
    end
  end

  describe '#GET /api/v1/users/check_username' do
    context 'when username is available' do
      let(:username) { 'available_username' }

      before { get '/api/v1/users/check_username', params: { username: username } }

      it 'returns available: true' do
        expect(json_response['available']).to be true
      end

      it_behaves_like 'successful status'
    end

    context 'when username is already taken' do
      let(:username) { user.username }

      before { get '/api/v1/users/check_username', params: { username: username } }

      it 'returns available: false' do
        expect(json_response['available']).to be false
      end

      it_behaves_like 'successful status'
    end

    context 'when username is already taken with surrounding spaces' do
      let(:username) { "  #{user.username}  " }

      before { get '/api/v1/users/check_username', params: { username: username } }

      it 'returns available: false' do
        expect(json_response['available']).to be false
      end

      it_behaves_like 'successful status'
    end
  end
end
