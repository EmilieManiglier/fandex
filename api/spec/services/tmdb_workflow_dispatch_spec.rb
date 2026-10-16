# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbWorkflowDispatch do
  subject(:dispatch) do
    described_class.call(media_types: ['movie', 'anime'], full_sync: true, pages: 25,
                         minimum_release_date: '2000-01-01')
  end

  let(:endpoint) { 'https://api.github.com/repos/example/fandex/actions/workflows/tmdb-sync.yml/dispatches' }
  let(:body) do
    { ref: 'production', inputs: { media_types: 'movie,anime', full_sync: 'true', pages: '25',
                                   minimum_release_date: '2000-01-01' } }.to_json
  end

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_GITHUB_REPOSITORY', nil).and_return('example/fandex')
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_GITHUB_TOKEN', nil).and_return('test-token')
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_GITHUB_REF', 'main').and_return('production')
  end

  it 'dispatches the workflow with string inputs and backend credentials' do
    request = stub_request(:post, endpoint).with(
      headers: { 'Authorization' => 'Bearer test-token', 'Accept' => 'application/vnd.github+json' },
      body: body
    ).to_return(status: 204)

    dispatch

    expect(request).to have_been_requested.once
  end

  it 'rejects missing configuration' do
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_GITHUB_TOKEN', nil).and_return(nil)

    expect { dispatch }.to raise_error(described_class::ConfigurationError)
  end

  it 'reports a GitHub rejection without exposing the response body' do
    stub_request(:post, endpoint).to_return(status: 403, body: 'private details')

    expect { dispatch }.to raise_error(described_class::DispatchError, 'GitHub rejected TMDB sync (HTTP 403)')
  end

  it 'reports connection failures' do
    stub_request(:post, endpoint).to_timeout

    expect { dispatch }.to raise_error(described_class::DispatchError, 'GitHub Actions is unavailable')
  end
end
