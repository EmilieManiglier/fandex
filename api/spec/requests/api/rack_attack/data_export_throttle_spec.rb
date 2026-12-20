# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Data export throttling' do
  let(:path) { '/api/v1/data_export' }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
    sign_in(create(:user))
  end

  context 'when performing up to 10 requests' do
    it 'does not throttle any of them' do
      10.times { get path }
      expect(response).not_to have_http_status(:too_many_requests)
    end
  end

  context 'when performing the 11th request' do
    before { 11.times { get path } }

    it 'throttles it' do
      expect(response).to have_http_status(:too_many_requests)
    end

    it 'returns an appropriate error message' do
      expect(response.parsed_body['error']).to include('Too many data exports')
    end
  end

  context 'with a format suffix' do
    before do
      10.times { get path }
      get "#{path}.json"
    end

    it 'counts the suffixed request with the others and throttles it' do
      expect(response).to have_http_status(:too_many_requests)
    end
  end
end
