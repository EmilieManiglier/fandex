# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::TmdbSyncsController, :aggregate_failures do
  describe 'POST /api/v1/tmdb_sync' do
    let(:params) do
      { media_types: ['movie', 'anime'], full_sync: true, pages: 25, minimum_release_date: '2000-01-01' }
    end

    context 'when the user is an admin' do
      before do
        sign_in(create(:user, :admin))
        allow(TmdbWorkflowDispatch).to receive(:call)
        post '/api/v1/tmdb_sync', params: params
      end

      it 'dispatches one workflow with all selected media types' do
        expect(response).to have_http_status(:accepted)
        expect(TmdbWorkflowDispatch).to have_received(:call).with(**params).once
      end
    end

    context 'when the user is not an admin' do
      before do
        sign_in(create(:user))
        allow(TmdbWorkflowDispatch).to receive(:call)
        post '/api/v1/tmdb_sync', params: params
      end

      it 'rejects the request without dispatching a workflow' do
        expect(response).to have_http_status(:unauthorized)
        expect(TmdbWorkflowDispatch).not_to have_received(:call)
      end
    end

    context 'when the page count exceeds the supported limit' do
      before do
        sign_in(create(:user, :admin))
        post '/api/v1/tmdb_sync', params: params.merge(pages: 101)
      end

      it 'rejects the request' do
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'when the minimum release date is invalid' do
      before do
        sign_in(create(:user, :admin))
        allow(TmdbWorkflowDispatch).to receive(:call)
        post '/api/v1/tmdb_sync', params: params.merge(minimum_release_date: '2026-02-30')
      end

      it 'rejects the request without dispatching a workflow' do
        expect(response).to have_http_status(:unprocessable_content)
        expect(TmdbWorkflowDispatch).not_to have_received(:call)
      end
    end

    [
      [TmdbWorkflowDispatch::ConfigurationError, :service_unavailable],
      [TmdbWorkflowDispatch::DispatchError, :bad_gateway]
    ].each do |error, status|
      context "when dispatch raises #{error}" do
        before do
          sign_in(create(:user, :admin))
          allow(TmdbWorkflowDispatch).to receive(:call).and_raise(error)
          post '/api/v1/tmdb_sync', params: params
        end

        it 'returns an explicit failure instead of accepting the import' do
          expect(response).to have_http_status(status)
          expect(response.parsed_body['errors']).to be_present
        end
      end
    end
  end
end
