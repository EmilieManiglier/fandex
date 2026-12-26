# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorkWatchCountsController do
  describe 'PUT /api/v1/works/:work_id/watch_count' do
    let!(:work) { create(:work, work_type: 'movie') }

    context 'when not authenticated' do
      before { put "/api/v1/works/#{work.slug}/watch_count", params: { count: 2 } }

      it_behaves_like 'unauthorized status'
    end

    context 'when the work is in the "Vu" list' do
      include_context 'with authenticated user'

      before do
        create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: work)
        put "/api/v1/works/#{work.slug}/watch_count", params: { count: 3 }
      end

      it_behaves_like 'successful status'

      it 'updates the watch count' do
        expect(user.work_watch_counts.find_by(work: work).count).to eq(3)
      end

      it 'returns the watch count' do
        expect(json_response).to eq('count' => 3)
      end
    end

    context 'with an invalid count' do
      include_context 'with authenticated user'

      before do
        create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: work)
        put "/api/v1/works/#{work.slug}/watch_count", params: { count: 0 }
      end

      it 'returns an unprocessable status' do
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'when the work is in the "À voir" list' do
      include_context 'with authenticated user'

      before do
        create(:list_work, list: user.lists.find_by!(slug: List::TO_WATCH_SLUG), work: work)
        put "/api/v1/works/#{work.slug}/watch_count", params: { count: 2 }
      end

      it 'returns a not found status, the count being read-only there' do
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the work is in no default list' do
      include_context 'with authenticated user'

      before { put "/api/v1/works/#{work.slug}/watch_count", params: { count: 2 } }

      it 'returns a not found status' do
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the work is a season of a main work in the "Vu" list' do
      include_context 'with authenticated user'

      let(:main_work) { create(:work, work_type: 'serie') }
      let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

      before do
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
        create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: main_work)
        put "/api/v1/works/#{season.slug}/watch_count", params: { count: 2 }
      end

      it 'returns a not found status, the count belonging to the main work' do
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the work does not exist' do
      include_context 'with authenticated user'

      before { put '/api/v1/works/unknown/watch_count', params: { count: 2 } }

      it 'returns a not found status' do
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
