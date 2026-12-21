# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WatchStatsController do
  describe 'GET /api/v1/watch_stats' do
    context 'when not authenticated' do
      before { get '/api/v1/watch_stats' }

      it_behaves_like 'unauthorized status'
    end

    context 'when authenticated' do
      include_context 'with authenticated user'

      let(:serie_to_complete) { create(:work, work_type: 'serie', title: 'Serie to complete') }

      before do
        watched_list = user.lists.find_by!(slug: List::WATCHED_SLUG)
        create(:list_work, list: watched_list, work: create(:work, work_type: 'movie', runtime: 95))
        create(:list_work, list: watched_list, work: create(:work, work_type: 'movie', original_language: 'ja'))
        create(:list_work, list: watched_list, work: serie_to_complete)
        get '/api/v1/watch_stats'
      end

      it_behaves_like 'successful status'

      it 'returns the total time of the current user' do
        expect(json_response).to include('total_minutes' => 205, 'estimated_minutes' => 110)
      end

      it 'returns the time by work type' do
        expect(json_response['by_type']['movie']).to include(
          'minutes' => 205, 'estimated_minutes' => 110, 'units_count' => 2, 'works_count' => 2, 'uncounted_works' => []
        )
      end

      it 'returns the time by original language' do
        expect(json_response['by_type']['movie']['languages'].first).to eq(
          'language' => 'ja', 'minutes' => 110, 'estimated_minutes' => 110, 'works_count' => 1
        )
      end

      it 'returns the works with an unknown number of episodes' do
        expect(json_response['by_type']['serie']['uncounted_works'].pluck('slug')).to eq([serie_to_complete.slug])
      end

      it 'returns every work type' do
        expect(json_response['by_type'].keys).to match_array(Work.work_types.keys)
      end

      it 'returns the standard runtimes used for the estimates' do
        expect(json_response['default_runtimes']).to eq(UserWatchStats::DEFAULT_RUNTIMES)
      end
    end
  end
end
