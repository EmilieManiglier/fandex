# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Password reset throttling' do
  let!(:user) { create(:user, email: 'test@example.com') }
  let(:params) { { user: { email: user.email } } }
  let(:path) { '/api/v1/users/password' }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  describe 'throttling by IP' do
    context 'when performing up to 5 requests' do
      it 'does not throttle any of the first 5 attempts' do
        5.times { post path, params: params }
        expect(response).not_to have_http_status(:too_many_requests)
      end
    end

    context 'when performing the 6th request' do
      before do
        5.times { post path, params: params }
        post path, params: params
      end

      it 'throttles the 6th request' do
        expect(response).to have_http_status(:too_many_requests)
      end

      it 'returns an appropriate error message' do
        expect(response.parsed_body['error']).to include('Too many password reset attempts')
      end
    end
  end

  describe 'throttling with a format suffix' do
    before do
      5.times { post path, params: params }
      post "#{path}.json", params: params
    end

    it 'counts the suffixed request with the others and throttles it' do
      expect(response).to have_http_status(:too_many_requests)
    end
  end

  describe 'throttling across different IPs' do
    it 'does not throttle when requests come from different IPs' do
      6.times do |i|
        post path, params: params, headers: { 'REMOTE_ADDR' => "10.0.0.#{i}" }
      end

      expect(response).not_to have_http_status(:too_many_requests)
    end
  end

  describe 'throttle expiration' do
    context 'when 1 hour has passed' do
      it 'resets the throttle counter' do
        5.times { post path, params: params }

        travel 1.hour do
          post path, params: params
          expect(response).not_to have_http_status(:too_many_requests)
        end
      end
    end
  end
end
