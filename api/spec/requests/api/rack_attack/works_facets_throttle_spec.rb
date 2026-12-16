# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Works facets throttling' do
  let(:path) { '/api/v1/works/facets' }
  let(:limit) { 3 }

  around do |example|
    original_limit = Rails.application.config.x.works_facets_throttle_limit
    Rails.application.config.x.works_facets_throttle_limit = limit
    example.run
  ensure
    Rails.application.config.x.works_facets_throttle_limit = original_limit
  end

  before do
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  it 'does not throttle requests within the limit' do
    limit.times { get path }

    expect(response).not_to have_http_status(:too_many_requests)
  end

  context 'when exceeding the limit' do
    before { (limit + 1).times { get path } }

    it 'throttles the request' do
      expect(response).to have_http_status(:too_many_requests)
    end

    it 'returns a filters specific error message' do
      expect(response.parsed_body['error']).to include('Too many filter requests')
    end
  end

  # Every request form that reaches WorksController#facets must count towards the same limit
  {
    'HEAD requests' => [:head, '/api/v1/works/facets', {}],
    'a format suffix' => [:get, '/api/v1/works/facets.json', {}],
    'a trailing slash' => [:get, '/api/v1/works/facets/', {}],
    'duplicate slashes' => [:get, '//api/v1/works//facets', {}],
    'a POST overridden to GET' => [:post, '/api/v1/works/facets', { _method: 'GET' }]
  }.each do |request_form, (verb, variant_path, variant_params)|
    it "throttles #{request_form} together with regular requests" do
      limit.times { get path }
      process(verb, variant_path, params: variant_params)

      expect(response).to have_http_status(:too_many_requests)
    end
  end

  it 'does not count the suggestions requests' do
    (limit + 1).times { get '/api/v1/works/suggestions', params: { search: 'a' } }
    get path

    expect(response).not_to have_http_status(:too_many_requests)
  end

  it 'does not throttle requests coming from different IPs' do
    (limit + 1).times { |i| get path, headers: { 'REMOTE_ADDR' => "10.0.0.#{i}" } }

    expect(response).not_to have_http_status(:too_many_requests)
  end
end
