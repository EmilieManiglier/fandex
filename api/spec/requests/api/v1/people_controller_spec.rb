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

      it 'returns the name, slug and photo of the latest credit' do
        expect(json_response.slice('id', 'slug', 'name', 'photo')).to eq(
          'id' => 6384, 'slug' => 'keanu-reeves', 'name' => 'Keanu Reeves', 'photo' => 'https://image.test/keanu.jpg'
        )
      end

      it 'returns the works, latest first' do
        expect(json_response['works'].pluck('slug')).to eq([john_wick.slug, matrix.slug])
      end

      it 'returns the character played in each work' do
        expect(json_response['works'].pluck('character')).to eq(['John Wick', 'Neo'])
      end
    end

    context 'when the person is requested by the slug of their name' do
      before { get '/api/v1/people/keanu-reeves' }

      it 'returns the person' do
        expect(json_response['id']).to eq(6384)
      end
    end

    context 'when homonyms share the slug' do
      before do
        create(:work, cast_members: [{ 'id' => 1, 'name' => 'Keanu Reeves' }])
        get '/api/v1/people/keanu-reeves'
      end

      it 'returns the one with the most works' do
        expect(json_response['id']).to eq(6384)
      end
    end

    context 'when the name has no slug' do
      before do
        create(:work, cast_members: [{ 'id' => 2_025_383, 'name' => '平野宏樹' }])
        get '/api/v1/people/2025383'
      end

      it 'returns a null slug' do
        expect(json_response['slug']).to be_nil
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

    context 'when signed out and the person was cached' do
      include_context 'with public cache'

      before do
        get '/api/v1/people/6384'
        matrix.update_column(:title, 'Changed without saving') # rubocop:disable Rails/SkipsModelValidations
        get '/api/v1/people/6384'
      end

      it 'returns the cached works' do
        expect(json_response['works'].pluck('title')).to eq(['John Wick', 'Matrix'])
      end
    end

    context 'when signed out and another page was cached' do
      include_context 'with public cache'

      before do
        get '/api/v1/people/6384', params: { limit: 1 }
        get '/api/v1/people/6384', params: { limit: 1, page: 2 }
      end

      it 'returns the requested page' do
        expect(json_response['works'].pluck('title')).to eq(['Matrix'])
      end
    end
  end
end
