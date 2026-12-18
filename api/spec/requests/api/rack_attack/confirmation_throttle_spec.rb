# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Confirmation throttling' do
  let(:path) { '/api/v1/users/confirmation' }
  let(:params) { { user: { email: 'unknown@mail.com', confirmation_code: '123456' } } }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  describe 'code requests' do
    context 'when performing up to 10 requests' do
      it 'does not throttle any of them' do
        10.times { post path, params: params }
        expect(response).not_to have_http_status(:too_many_requests)
      end
    end

    context 'when performing the 11th request' do
      before { 11.times { post path, params: params } }

      it 'throttles it' do
        expect(response).to have_http_status(:too_many_requests)
      end

      it 'returns an appropriate error message' do
        expect(response.parsed_body['error']).to include('Too many confirmation codes requested')
      end
    end

    context 'with a format suffix' do
      before do
        10.times { post path, params: params }
        post "#{path}.json", params: params
      end

      it 'counts the suffixed request with the others and throttles it' do
        expect(response).to have_http_status(:too_many_requests)
      end
    end
  end

  describe 'code attempts' do
    context 'when performing up to 20 attempts' do
      it 'does not throttle any of them' do
        20.times { put path, params: params }
        expect(response).not_to have_http_status(:too_many_requests)
      end
    end

    context 'when performing the 21st attempt' do
      before { 21.times { put path, params: params } }

      it 'throttles it' do
        expect(response).to have_http_status(:too_many_requests)
      end

      it 'returns an appropriate error message' do
        expect(response.parsed_body['error']).to include('Too many confirmation attempts')
      end
    end

    context 'when 1 hour has passed' do
      it 'resets the throttle counter' do
        20.times { put path, params: params }

        travel 1.hour do
          put path, params: params
          expect(response).not_to have_http_status(:too_many_requests)
        end
      end
    end
  end
end
