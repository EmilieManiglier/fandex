# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Contact messages throttling' do
  let(:params) do
    { contact_message: { name: 'Jane', email: 'jane@example.com', subject: 'other', message: 'Hello from Jane' } }
  end
  let(:path) { '/api/v1/contact_messages' }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  describe 'throttling by IP' do
    context 'when performing up to 5 requests' do
      it 'does not throttle any of the first 5 messages' do
        5.times { post path, params: params }
        expect(response).not_to have_http_status(:too_many_requests)
      end
    end

    context 'when performing the 6th request' do
      before do
        6.times { post path, params: params }
      end

      it 'throttles the 6th request' do
        expect(response).to have_http_status(:too_many_requests)
      end

      it 'returns an appropriate error message' do
        expect(response.parsed_body['error']).to include('Too many contact messages sent')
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

  describe 'throttle expiration' do
    it 'resets the throttle counter after 1 hour' do
      5.times { post path, params: params }

      travel 1.hour do
        post path, params: params
        expect(response).not_to have_http_status(:too_many_requests)
      end
    end
  end
end
