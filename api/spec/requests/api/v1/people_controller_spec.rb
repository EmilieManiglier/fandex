# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::People' do
  let(:keanu) { { 'id' => 6384, 'name' => 'Keanu Reeves', 'character' => 'Neo', 'photo' => nil } }
  let!(:matrix) do
    create(:work, title: 'Matrix', release_date: '1999-03-31', original_language: 'en',
                  cast_members: [keanu], credits_synced_at: 1.month.ago)
  end
  let!(:john_wick) do
    create(:work, title: 'John Wick', release_date: '2014-10-24', original_language: 'en',
                  cast_members: [keanu.merge('character' => 'John Wick', 'photo' => 'https://image.test/keanu.jpg')],
                  credits_synced_at: 1.day.ago)
  end

  describe 'GET /api/v1/people/:id' do
    context 'when the person played in works of the catalogue' do
      before { get '/api/v1/people/6384' }

      it 'returns a successful status' do
        expect(response).to have_http_status(:ok)
      end

      it 'returns the name and photo of the latest credit' do
        expect(json_response.slice('id', 'name', 'photo'))
          .to eq('id' => 6384, 'name' => 'Keanu Reeves', 'photo' => 'https://image.test/keanu.jpg')
      end

      it 'returns the works, latest first' do
        expect(json_response['works'].pluck('slug')).to eq([john_wick.slug, matrix.slug])
      end

      it 'returns the character played in each work' do
        expect(json_response['works'].pluck('character')).to eq(['John Wick', 'Neo'])
      end
    end

    context 'when a season has the person in its cast' do
      before do
        create(:work, work_type: 'serie', parent_work: create(:work, work_type: 'serie'), season_number: 1,
                      cast_members: [keanu])
        get '/api/v1/people/6384'
      end

      it 'returns the main works only' do
        expect(json_response['works'].size).to eq(2)
      end
    end

    context 'when the user hides some content' do
      before do
        sign_in(create(:user, hidden_content: { movie: ['en'] }))
        get '/api/v1/people/6384'
      end

      it 'returns the person' do
        expect(json_response['name']).to eq('Keanu Reeves')
      end

      it 'leaves the hidden works out' do
        expect(json_response['works']).to be_empty
      end
    end

    context 'when the person is in no work' do
      before { get '/api/v1/people/1' }

      it 'returns not found' do
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the id is not a number' do
      before { get '/api/v1/people/keanu' }

      it 'returns not found' do
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
