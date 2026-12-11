# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::ExternalWorksController do
  describe '#GET /api/v1/external_works' do
    let(:results) { [{ title: 'Solo Leveling', source: 'anilist', anilist_id: 105_398 }] }

    before { allow(ExternalWorkSearch).to receive(:call).and_return(results) }

    context 'when the user is an admin' do
      include_context 'with authenticated admin'

      before { get '/api/v1/external_works', params: { query: ' solo ', work_type: 'manhwa' } }

      it 'returns an ok status' do
        expect(response).to have_http_status(:ok)
      end

      it 'searches the trimmed title for the requested work type' do
        expect(ExternalWorkSearch).to have_received(:call).with(query: 'solo', work_type: 'manhwa')
      end

      it 'returns the search results' do
        expect(json_response['results'].first['anilist_id']).to eq(105_398)
      end
    end

    context 'when the query is too short' do
      include_context 'with authenticated admin'

      before { get '/api/v1/external_works', params: { query: 's', work_type: 'manhwa' } }

      it 'returns no results' do
        expect(json_response['results']).to eq([])
      end

      it 'does not call the external APIs' do
        expect(ExternalWorkSearch).not_to have_received(:call)
      end
    end

    context 'when the work type is invalid' do
      include_context 'with authenticated admin'

      before { get '/api/v1/external_works', params: { query: 'solo', work_type: 'book' } }

      it 'returns an unprocessable status' do
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'when the external API is unavailable' do
      include_context 'with authenticated admin'

      before do
        allow(ExternalWorkSearch).to receive(:call).and_raise(ExternalWorkSearch::SearchError, 'Rate limit exceeded')
        get '/api/v1/external_works', params: { query: 'solo', work_type: 'manhwa' }
      end

      it 'returns a bad gateway status' do
        expect(response).to have_http_status(:bad_gateway)
      end
    end

    context 'when the user is not an admin' do
      include_context 'with authenticated user'

      before { get '/api/v1/external_works', params: { query: 'solo', work_type: 'manhwa' } }

      it 'returns an unauthorized status' do
        expect(response).to have_http_status(:unauthorized)
      end

      it 'does not call the external APIs' do
        expect(ExternalWorkSearch).not_to have_received(:call)
      end
    end

    context 'when the user is anonymous' do
      before { get '/api/v1/external_works', params: { query: 'solo', work_type: 'manhwa' } }

      it 'returns an unauthorized status' do
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
