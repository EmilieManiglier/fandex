# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Anilist::Client do
  describe '#popular_manga' do
    subject(:popular_manga) { described_class.new.popular_manga(country: 'KR', page: 2) }

    let(:page) { { 'pageInfo' => { 'currentPage' => 2, 'hasNextPage' => true }, 'media' => [{ 'id' => 1 }] } }
    let(:headers) { { 'Content-Type' => 'application/json' } }

    before do
      stub_request(:post, described_class::URL)
        .to_return(status: 200, body: { data: { Page: page } }.to_json, headers: headers)
    end

    it 'returns the requested page' do
      expect(popular_manga).to eq(page)
    end

    it 'requests the most popular mangas of the given country and page' do
      popular_manga
      body = hash_including('variables' => hash_including('page' => 2, 'perPage' => 50, 'country' => 'KR'))
      expect(a_request(:post, described_class::URL).with(body: body)).to have_been_made
    end

    context 'when AniList returns GraphQL errors' do
      before do
        stub_request(:post, described_class::URL)
          .to_return(status: 200, body: { errors: [{ message: 'Invalid query' }] }.to_json, headers: headers)
      end

      it 'raises an AniList error' do
        expect { popular_manga }.to raise_error(ExternalApis::Anilist::AnilistError, /Invalid query/)
      end
    end

    context 'when AniList keeps answering with server errors' do
      before do
        stub_request(:post, described_class::URL).to_return(status: 503, body: '{}', headers: headers)
        allow_any_instance_of(Faraday::Retry::Middleware).to receive(:sleep) # rubocop:disable RSpec/AnyInstance
      end

      it 'raises an AniList error after retrying' do
        expect { popular_manga }.to raise_error(ExternalApis::Anilist::AnilistError, /503/)
      end

      it 'retries the request three times by default' do
        suppress(ExternalApis::Anilist::AnilistError) { popular_manga }
        expect(a_request(:post, described_class::URL)).to have_been_made.times(4)
      end
    end

    context 'without retries' do
      subject(:popular_manga) { described_class.new(retries: 0).popular_manga(country: 'KR') }

      before { stub_request(:post, described_class::URL).to_return(status: 503, body: '{}', headers: headers) }

      it 'sends the request only once' do
        suppress(ExternalApis::Anilist::AnilistError) { popular_manga }
        expect(a_request(:post, described_class::URL)).to have_been_made.once
      end
    end
  end

  describe '#search_manga' do
    subject(:search_manga) { described_class.new.search_manga('lecteur omniscient', country: 'KR', limit: 5) }

    let(:headers) { { 'Content-Type' => 'application/json' } }
    let(:media) { [{ 'id' => 119_257 }] }

    before do
      body = { data: { Page: { pageInfo: { hasNextPage: false }, media: media } } }
      stub_request(:post, described_class::URL).to_return(status: 200, body: body.to_json, headers: headers)
    end

    it 'returns the matching media' do
      expect(search_manga).to eq(media)
    end

    it 'leaves out the country when searching every country' do
      described_class.new.search_manga('lecteur omniscient')
      sent_variables = ->(request) { JSON.parse(request.body)['variables'] }
      expect(a_request(:post, described_class::URL).with { |request| sent_variables.call(request).exclude?('country') })
        .to have_been_made
    end

    it 'searches the title among the works of the given country, best matches first' do
      search_manga
      variables = { 'page' => 1, 'perPage' => 5, 'country' => 'KR', 'search' => 'lecteur omniscient',
                    'sort' => ['SEARCH_MATCH', 'POPULARITY_DESC'] }
      body = hash_including('variables' => variables)
      expect(a_request(:post, described_class::URL).with(body: body)).to have_been_made
    end
  end
end
