# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorksController do
  describe '#GET /api/v1/works' do
    before do
      create_list(:work, 10)
      get '/api/v1/works', params: { page: 1, limit: 5 }
    end

    it_behaves_like 'successful status'
    it_behaves_like 'json content type'

    it 'returns works ordered by release date' do
      expect(json_response['works'].first['release_date']).to be >= json_response['works'].last['release_date']
    end

    context 'with pagination' do
      let(:expected_meta) do
        {
          limit: 5,
          next: 2,
          page: 1,
          count: 10
        }
      end

      it 'returns paginated works' do
        expect(json_response['works'].size).to eq(5)
      end

      it 'returns pagination meta' do
        expect(json_response['meta']).to eq(expected_meta.stringify_keys)
      end
    end
  end
end
