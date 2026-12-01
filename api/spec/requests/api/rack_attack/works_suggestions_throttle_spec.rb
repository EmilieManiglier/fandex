# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Works suggestions throttling' do
  let(:path) { '/api/v1/works/suggestions' }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  it 'does not throttle the first 120 requests of a minute' do
    120.times { get path, params: { search: 'a' } }

    expect(response).not_to have_http_status(:too_many_requests)
  end

  context 'when performing the 121st request' do
    before { 121.times { get path, params: { search: 'a' } } }

    it 'throttles the request' do
      expect(response).to have_http_status(:too_many_requests)
    end

    it 'returns a search specific error message' do
      expect(response.parsed_body['error']).to include('Too many search requests')
    end
  end
end
