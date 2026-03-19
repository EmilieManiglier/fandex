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
  end

  describe '#GET /api/v1/users/me' do
    context 'when user is authenticated' do
      let(:user) { create(:user) }

      before do
        sign_in(user)
        get '/api/v1/users/me'
      end

      it_behaves_like 'successful status'

      it 'returns the current user' do
        expect(json_response['email']).to eq(user.email)
      end
    end

    context 'when user is not authenticated' do
      before { get '/api/v1/users/me' }

      it_behaves_like 'unauthorized status'
    end
  end
end
