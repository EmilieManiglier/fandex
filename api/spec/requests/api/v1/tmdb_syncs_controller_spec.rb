# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::TmdbSyncsController do
  describe 'POST /api/v1/tmdb_sync' do
    let(:params) do
      { media_types: %w[movie anime], full_sync: true, pages: 25, minimum_release_date: '2000-01-01' }
    end

    context 'when the user is an admin' do
      before do
        sign_in(create(:user, :admin))
        allow(TmdbSyncJob).to receive(:perform_later)
        post '/api/v1/tmdb_sync', params: params
      end

      it 'queues each selected media type with the requested options' do
        expect(response).to have_http_status(:accepted)
        expect(TmdbSyncJob).to have_received(:perform_later).with(
          media_type: :movies,
          full_sync: true,
          pages: 25,
          max_pages: 25,
          minimum_release_date: '2000-01-01'
        )
        expect(TmdbSyncJob).to have_received(:perform_later).with(
          media_type: :anime,
          full_sync: true,
          pages: 25,
          max_pages: 25,
          minimum_release_date: '2000-01-01'
        )
      end
    end

    context 'when the user is not an admin' do
      before do
        sign_in(create(:user))
        allow(TmdbSyncJob).to receive(:perform_later)
        post '/api/v1/tmdb_sync', params: params
      end

      it 'rejects the request without queuing jobs' do
        expect(response).to have_http_status(:unauthorized)
        expect(TmdbSyncJob).not_to have_received(:perform_later)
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
        allow(TmdbSyncJob).to receive(:perform_later)
        post '/api/v1/tmdb_sync', params: params.merge(minimum_release_date: '2026-02-30')
      end

      it 'rejects the request without queuing jobs' do
        expect(response).to have_http_status(:unprocessable_content)
        expect(TmdbSyncJob).not_to have_received(:perform_later)
      end
    end
  end
end
