# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Comment reports throttling' do
  let(:path) { '/api/v1/works/some-work/comments/1/report' }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  describe 'throttling by IP' do
    context 'when performing up to 10 requests' do
      it 'does not throttle any of the first 10 reports' do
        10.times { post path, params: { reason: 'spam' } }
        expect(response).not_to have_http_status(:too_many_requests)
      end
    end

    context 'when performing the 11th request' do
      before do
        11.times { post path, params: { reason: 'spam' } }
      end

      it 'throttles the 11th request' do
        expect(response).to have_http_status(:too_many_requests)
      end

      it 'returns an appropriate error message' do
        expect(response.parsed_body['error']).to include('Too many comment reports sent')
      end
    end
  end

  describe 'throttling with a format suffix' do
    before do
      10.times { post path, params: { reason: 'spam' } }
      post "#{path}.json", params: { reason: 'spam' }
    end

    it 'counts the suffixed request with the others and throttles it' do
      expect(response).to have_http_status(:too_many_requests)
    end
  end
end
