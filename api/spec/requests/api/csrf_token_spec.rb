# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'CSRF token' do
  describe 'POST /api/v1/users/password with an invalid CSRF token' do
    before do
      post '/api/v1/users/password', params: { user: { email: 'nobody@mail.com' } },
                                     headers: { 'X-CSRF-Token' => 'stale-token' }
    end

    it_behaves_like 'unauthorized status'

    it 'returns an invalid authenticity token error' do
      expect(json_response['errors']).to eq(['invalid_authenticity_token'])
    end

    it 'sends a fresh CSRF token' do
      expect(response.cookies['_fandex_csrf_token']).to be_present
    end
  end

  describe 'POST /api/v1/users/password with the refreshed CSRF token' do
    before do
      post '/api/v1/users/password', params: { user: { email: 'nobody@mail.com' } },
                                     headers: { 'X-CSRF-Token' => 'stale-token' }
      post '/api/v1/users/password', params: { user: { email: 'nobody@mail.com' } },
                                     headers: { 'X-CSRF-Token' => response.cookies['_fandex_csrf_token'] }
    end

    it 'passes the CSRF verification' do
      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
