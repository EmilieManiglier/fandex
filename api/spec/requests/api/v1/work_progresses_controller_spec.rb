# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorkProgressesController do
  describe 'authentication' do
    it 'returns unauthorized when not authenticated' do
      put '/api/v1/works/some-work/progress', params: { current_unit: 3 }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    let!(:work) { create(:work, work_type: 'manga', chapter_count: 123) }

    describe 'PUT /api/v1/works/:work_id/progress' do
      context 'without an existing progression' do
        before { put "/api/v1/works/#{work.slug}/progress", params: { current_unit: 55 } }

        it_behaves_like 'created status'

        it 'creates a progression for the current user' do
          expect(user.work_progresses.find_by(work: work).current_unit).to eq(55)
        end

        it 'returns the progression' do
          expect(json_response).to eq('current_unit' => 55, 'total' => 123, 'unit' => 'chapter', 'percentage' => 45)
        end
      end

      context 'with an existing progression' do
        before do
          create(:work_progress, user: user, work: work, current_unit: 10)
          patch "/api/v1/works/#{work.slug}/progress", params: { current_unit: 11 }
        end

        it_behaves_like 'successful status'

        it 'updates the existing progression' do
          expect(user.work_progresses.find_by(work: work).current_unit).to eq(11)
        end
      end

      context 'with a work whose total is 0' do
        let!(:work) { create(:work, work_type: 'serie', episode_count: 0) }

        before { put "/api/v1/works/#{work.slug}/progress", params: { current_unit: 3 } }

        it_behaves_like 'created status'
      end

      context 'with a current unit above the number of chapters' do
        before { put "/api/v1/works/#{work.slug}/progress", params: { current_unit: 124 } }

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end

        it 'does not create a progression' do
          expect(user.work_progresses.find_by(work: work)).to be_nil
        end
      end

      context 'with a main work tracked season by season' do
        before do
          create(:work, work_type: 'manga', parent_work: work, season_number: 1, chapter_count: 50)
          put "/api/v1/works/#{work.slug}/progress", params: { current_unit: 1 }
        end

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context 'with a movie' do
        before { put "/api/v1/works/#{create(:work, work_type: 'movie').slug}/progress", params: { current_unit: 1 } }

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context 'without current unit' do
        before { put "/api/v1/works/#{work.slug}/progress", params: {} }

        it 'returns bad request' do
          expect(response).to have_http_status(:bad_request)
        end
      end

      context 'when the first chapter is read' do
        before { put "/api/v1/works/#{work.slug}/progress", params: { current_unit: 1 } }

        it 'adds the work to the "Vu" list of the current user' do
          expect(user.lists.find_by!(slug: List::WATCHED_SLUG).works).to include(work)
        end
      end

      context 'with an unknown work' do
        before { put '/api/v1/works/unknown/progress', params: { current_unit: 1 } }

        it 'returns not found' do
          expect(response).to have_http_status(:not_found)
        end
      end
    end

    describe 'POST /api/v1/works/:work_id/progress/complete_seasons' do
      let(:main_work) { create(:work, work_type: 'anime', episode_count: nil) }
      let!(:season) { create(:work, work_type: 'anime', parent_work: main_work, season_number: 1, episode_count: 12) }

      context 'with a main work tracked season by season' do
        before { post "/api/v1/works/#{main_work.slug}/progress/complete_seasons" }

        it_behaves_like 'successful status'

        it 'completes its seasons' do
          expect(user.work_progresses.find_by(work: season).current_unit).to eq(12)
        end

        it 'adds it to the "Vu" list of the current user' do
          expect(user.lists.find_by!(slug: List::WATCHED_SLUG).works).to include(main_work)
        end

        it 'returns the refreshed work with its summed progression' do
          expect(json_response['user_progress']).to include('current_unit' => 12, 'completed_seasons' => 1)
        end
      end

      context 'with a main work whose seasons have no known number of episodes' do
        before do
          season.update!(episode_count: nil)
          post "/api/v1/works/#{main_work.slug}/progress/complete_seasons"
        end

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context 'with a work without seasons' do
        before { post "/api/v1/works/#{work.slug}/progress/complete_seasons" }

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context 'with a season' do
        before { post "/api/v1/works/#{season.slug}/progress/complete_seasons" }

        it 'returns unprocessable content' do
          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end

    describe 'DELETE /api/v1/works/:work_id/progress' do
      before do
        create(:work_progress, user: user, work: work, current_unit: 10)
        delete "/api/v1/works/#{work.slug}/progress"
      end

      it 'returns no content' do
        expect(response).to have_http_status(:no_content)
      end

      it 'deletes the current user progression' do
        expect(user.work_progresses.find_by(work: work)).to be_nil
      end
    end
  end
end
