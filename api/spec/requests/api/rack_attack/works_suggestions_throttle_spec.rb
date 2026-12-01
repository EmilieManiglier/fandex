# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Works suggestions throttling' do
  let(:path) { '/api/v1/works/suggestions' }
  let(:limit) { 3 }

  around do |example|
    original_limit = Rails.application.config.x.works_suggestions_throttle_limit
    Rails.application.config.x.works_suggestions_throttle_limit = limit
    example.run
  ensure
    Rails.application.config.x.works_suggestions_throttle_limit = original_limit
  end

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  it 'does not throttle requests within the limit' do
    limit.times { get path, params: { search: 'a' } }

    expect(response).not_to have_http_status(:too_many_requests)
  end

  context 'when exceeding the limit' do
    before { (limit + 1).times { get path, params: { search: 'a' } } }

    it 'throttles the request' do
      expect(response).to have_http_status(:too_many_requests)
    end

    it 'returns a search specific error message' do
      expect(response.parsed_body['error']).to include('Too many search requests')
    end
  end

  it 'does not throttle requests coming from different IPs' do
    (limit + 1).times { |i| get path, params: { search: 'a' }, headers: { 'REMOTE_ADDR' => "10.0.0.#{i}" } }

    expect(response).not_to have_http_status(:too_many_requests)
  end
end
