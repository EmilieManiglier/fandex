# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorkRatingsController do
  describe 'authentication' do
    it 'returns unauthorized when not authenticated' do
      post '/api/v1/works/some-work/rating', params: { score: 8.0 }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    let!(:work) { create(:work, tmdb_rating: 8.0) }

    describe 'POST /api/v1/works/:work_id/rating' do
      before do
        post "/api/v1/works/#{work.slug}/rating", params: { score: 10.0 }
      end

      it_behaves_like 'created status'

      it 'creates a rating for the current user' do
        expect(user.work_ratings.find_by(work: work).score).to eq(10.0)
      end

      it 'returns the recalculated global rating' do
        expect(json_response['global_rating']).to eq(9.0)
      end

      it 'returns the current user rating' do
        expect(json_response['user_rating']).to eq(10.0)
      end
    end

    describe 'POST /api/v1/works/:work_id/rating on a season' do
      let!(:main_work) { create(:work, work_type: 'serie', tmdb_rating: nil) }
      let!(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, tmdb_rating: nil) }

      before do
        post "/api/v1/works/#{season.slug}/rating", params: { score: 7.0 }
      end

      it_behaves_like 'created status'

      it 'creates a rating for the season' do
        expect(user.work_ratings.find_by(work: season).score).to eq(7.0)
      end

      it 'recalculates the global rating of the main work' do
        expect(main_work.reload.global_rating).to eq(7.0)
      end
    end

    describe 'POST /api/v1/works/:work_id/rating on a main work with seasons' do
      let!(:main_work) { create(:work, work_type: 'serie') }

      before do
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)
        post "/api/v1/works/#{main_work.slug}/rating", params: { score: 7.0 }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'does not create a rating' do
        expect(user.work_ratings.find_by(work: main_work)).to be_nil
      end
    end

    describe 'PATCH /api/v1/works/:work_id/rating' do
      before do
        create(:work_rating, user: user, work: work, score: 6.0)
        patch "/api/v1/works/#{work.slug}/rating", params: { score: 10.0 }
      end

      it_behaves_like 'successful status'

      it 'updates the existing rating' do
        expect(user.work_ratings.find_by(work: work).score).to eq(10.0)
      end

      it 'returns the recalculated global rating' do
        expect(json_response['global_rating']).to eq(9.0)
      end
    end

    describe 'DELETE /api/v1/works/:work_id/rating' do
      before do
        create(:work_rating, user: user, work: work, score: 6.0)
        delete "/api/v1/works/#{work.slug}/rating"
      end

      it_behaves_like 'successful status'

      it 'deletes the current user rating' do
        expect(user.work_ratings.find_by(work: work)).to be_nil
      end

      it 'returns the TMDB rating as the global rating' do
        expect(json_response['global_rating']).to eq(8.0)
      end
    end
  end
end
