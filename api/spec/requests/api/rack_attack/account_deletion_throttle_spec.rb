# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Account deletion throttling' do
  let(:path) { '/api/v1/users' }
  let(:params) { { user: { current_password: 'wrong' } } }

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
    sign_in(create(:user))
  end

  context 'when performing up to 10 attempts' do
    it 'does not throttle any of them' do
      10.times { delete path, params: params }
      expect(response).not_to have_http_status(:too_many_requests)
    end
  end

  context 'when performing the 11th attempt' do
    before { 11.times { delete path, params: params } }

    it 'throttles it' do
      expect(response).to have_http_status(:too_many_requests)
    end

    it 'returns an appropriate error message' do
      expect(response.parsed_body['error']).to include('Too many account deletion attempts')
    end
  end

  context 'with a format suffix' do
    before do
      10.times { delete path, params: params }
      delete "#{path}.json", params: params
    end

    it 'counts the suffixed request with the others and throttles it' do
      expect(response).to have_http_status(:too_many_requests)
    end
  end
end
