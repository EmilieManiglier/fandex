# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorkWatchDatesController do
  describe 'authentication' do
    it 'returns unauthorized when not authenticated' do
      put '/api/v1/works/some-work/watch_date', params: { year: 2020 }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    let!(:work) { create(:work, work_type: 'movie') }

    describe 'PUT /api/v1/works/:work_id/watch_date' do
      context 'without an existing watch date' do
        before { put "/api/v1/works/#{work.slug}/watch_date", params: { year: 2020, month: 5, day: 14 } }

        it_behaves_like 'created status'

        it 'creates a watch date for the current user' do
          expect(user.work_watch_dates.find_by(work: work)).to have_attributes(year: 2020, month: 5, day: 14)
        end

        it 'returns the watch date' do
          expect(json_response).to eq('year' => 2020, 'month' => 5, 'day' => 14)
        end
      end

      context 'with a year only' do
        before { put "/api/v1/works/#{work.slug}/watch_date", params: { year: 2020 } }

        it 'returns null month and day' do
          expect(json_response).to eq('year' => 2020, 'month' => nil, 'day' => nil)
        end
      end

      context 'with an existing watch date' do
        before do
          create(:work_watch_date, user: user, work: work, year: 2010, month: 2, day: 3)
          patch "/api/v1/works/#{work.slug}/watch_date", params: { year: 2011 }
        end

        it_behaves_like 'successful status'

        it 'replaces the existing watch date' do
          expect(user.work_watch_dates.find_by(work: work)).to have_attributes(year: 2011, month: nil, day: nil)
        end
      end

      context 'with a season' do
        let(:season) do
          create(:work, work_type: 'serie', parent_work: create(:work, work_type: 'serie'), season_number: 1)
        end

        before { put "/api/v1/works/#{season.slug}/watch_date", params: { year: 2020 } }

        it_behaves_like 'created status'
      end

      context 'with a day that does not exist' do
        before { put "/api/v1/works/#{work.slug}/watch_date", params: { year: 2021, month: 2, day: 29 } }

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end

        it 'does not create a watch date' do
          expect(user.work_watch_dates.find_by(work: work)).to be_nil
        end
      end

      context 'with a date in the future' do
        before do
          travel_to Time.zone.local(2026, 6, 15, 12)
          put "/api/v1/works/#{work.slug}/watch_date", params: { year: 2027 }
        end

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context 'without year' do
        before { put "/api/v1/works/#{work.slug}/watch_date", params: { month: 5 } }

        it 'returns bad request' do
          expect(response).to have_http_status(:bad_request)
        end
      end

      context 'with an unknown work' do
        before { put '/api/v1/works/unknown/watch_date', params: { year: 2020 } }

        it 'returns not found' do
          expect(response).to have_http_status(:not_found)
        end
      end
    end

    describe 'DELETE /api/v1/works/:work_id/watch_date' do
      context 'with an existing watch date' do
        before do
          create(:work_watch_date, user: user, work: work)
          delete "/api/v1/works/#{work.slug}/watch_date"
        end

        it 'returns no content' do
          expect(response).to have_http_status(:no_content)
        end

        it 'deletes the current user watch date' do
          expect(user.work_watch_dates.find_by(work: work)).to be_nil
        end
      end

      context 'without watch date' do
        before { delete "/api/v1/works/#{work.slug}/watch_date" }

        it 'returns not found' do
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
