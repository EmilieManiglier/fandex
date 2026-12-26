# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::SessionsController do
  describe '#POST /api/v1/users/sign_in' do
    let(:user) { create(:user) }
    let(:params) do
      {
        email: user.email,
        password: user.password
      }
    end

    before { post '/api/v1/users/sign_in', params: { user: params } }

    it_behaves_like 'created status'

    it 'returns the private fields of the signed in user' do
      expect(json_response['email']).to eq(user.email)
    end
  end

  describe '#POST /api/v1/users/sign_in with an unconfirmed email' do
    let(:user) { create(:user, :unconfirmed) }

    before { post '/api/v1/users/sign_in', params: { user: { email: user.email, password: user.password } } }

    it_behaves_like 'unauthorized status'

    # The front app asks for the confirmation code instead of reporting wrong credentials
    it 'returns the unconfirmed reason' do
      expect(json_response['reason']).to eq('unconfirmed')
    end
  end

  describe '#POST /api/v1/users/sign_in with a suspended account' do
    let(:user) { create(:user, :suspended) }

    before { post '/api/v1/users/sign_in', params: { user: { email: user.email, password: user.password } } }

    it_behaves_like 'unauthorized status'

    # The front app tells the user to contact an admin instead of reporting wrong credentials
    it 'returns the suspended reason' do
      expect(json_response['reason']).to eq('suspended')
    end
  end

  describe '#POST /api/v1/users/sign_in with a wrong password' do
    let(:user) { create(:user) }

    before { post '/api/v1/users/sign_in', params: { user: { email: user.email, password: 'wrong' } } }

    it 'returns the invalid reason' do
      expect(json_response['reason']).to eq('invalid')
    end
  end

  describe '#POST /api/v1/users/sign_in with remember me' do
    let(:user) { create(:user) }

    before do
      post '/api/v1/users/sign_in', params: { user: { email: user.email, password: user.password, remember_me: true } }
    end

    it 'sets the remember cookie' do
      expect(response.cookies['remember_user_token']).to be_present
    end
  end

  describe '#POST /api/v1/users/sign_in without remember me' do
    let(:user) { create(:user) }

    before { post '/api/v1/users/sign_in', params: { user: { email: user.email, password: user.password } } }

    it 'does not set the remember cookie' do
      expect(response.cookies).not_to have_key('remember_user_token')
    end
  end

  # The session cookie expires after a day without visit, the remember cookie signs the user back in
  describe 'remembered session' do
    let(:user) { create(:user) }
    let(:remember_me) { true }

    before do
      post '/api/v1/users/sign_in',
           params: { user: { email: user.email, password: user.password, remember_me: remember_me } }
    end

    context 'when the session has expired' do
      before do
        travel 2.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'successful status'
    end

    context 'when the session has expired without remember me' do
      let(:remember_me) { false }

      before do
        travel 2.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'unauthorized status'
    end

    context 'when the remember period is over' do
      before do
        travel 31.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'unauthorized status'
    end

    context 'when the user came back during the remember period' do
      before do
        travel 2.days
        get '/api/v1/users/me'
        travel 29.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'successful status'
    end

    # The session never expires: the remember cookie is renewed by ApiConcern#refresh_remember_me
    context 'when the user visits every day' do
      before do
        travel 23.hours
        get '/api/v1/users/me'
        travel 23.hours
        get '/api/v1/users/me'
      end

      it 'renews the remember cookie' do
        expect(response.cookies['remember_user_token']).to be_present
      end
    end

    context 'when the user visits again within a day' do
      before do
        travel 23.hours
        get '/api/v1/users/me'
      end

      it 'does not renew the remember cookie' do
        expect(response.cookies).not_to have_key('remember_user_token')
      end
    end

    context 'when the user has signed out' do
      before do
        # The CSRF token is renewed on sign in
        delete '/api/v1/users/sign_out', headers: { 'X-CSRF-Token' => cookies['_fandex_csrf_token'] }
        travel 2.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'unauthorized status'
    end

    context 'when the user is suspended' do
      before do
        user.suspend!
        travel 2.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'unauthorized status'
    end

    context 'when the password is changed on another device' do
      before do
        user.update!(password: 'new_password', password_confirmation: 'new_password')
        travel 2.days
        get '/api/v1/users/me'
      end

      it_behaves_like 'unauthorized status'
    end
  end

  describe '#DELETE /api/v1/users/sign_out' do
    before do
      sign_in(create(:admin_user))
      sign_in(create(:user))
      delete '/api/v1/users/sign_out'
      get '/admin', as: :html
    end

    # ActiveAdmin and the API share the same session
    it 'keeps the admin user signed in on ActiveAdmin' do
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#GET /api/v1/users/me' do
    context 'when user is authenticated' do
      let(:user) { create(:user, hidden_content: { movie: ['ko'] }) }

      before do
        sign_in(user)
        get '/api/v1/users/me'
      end

      it_behaves_like 'successful status'

      it 'returns the current user' do
        expect(json_response['email']).to eq(user.email)
      end

      it 'returns whether the current user publishes their real name' do
        expect(json_response['show_real_name']).to be(false)
      end

      it 'returns whether the current user gets the release emails' do
        expect(json_response['release_email_notifications']).to be(true)
      end

      it 'returns the content hidden by the current user' do
        expect(json_response['hidden_content']).to eq({ 'movie' => ['ko'] })
      end

      it 'returns null avatar options when no DiceBear avatar is chosen' do
        expect(json_response['avatar_options']).to be_nil
      end
    end

    # Signed out on the next request, without waiting for the session to expire
    context 'when user is suspended while signed in' do
      let(:user) { create(:user) }

      before do
        sign_in(user)
        user.suspend!
        get '/api/v1/users/me'
      end

      it_behaves_like 'unauthorized status'

      # The front app signs the user out and tells them why
      it 'returns the suspended reason' do
        expect(json_response['reason']).to eq('suspended')
      end
    end

    context 'when user is not authenticated' do
      before { get '/api/v1/users/me' }

      it_behaves_like 'unauthorized status'
    end
  end
end
