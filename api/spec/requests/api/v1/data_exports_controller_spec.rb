# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::DataExportsController do
  describe 'GET /api/v1/data_export' do
    context 'when not authenticated' do
      before { get '/api/v1/data_export' }

      it_behaves_like 'unauthorized status'
    end

    context 'when authenticated' do
      include_context 'with authenticated user'

      before { get '/api/v1/data_export' }

      it_behaves_like 'successful status'

      it 'returns the personal data of the current user' do
        expect(json_response['account']['email']).to eq(user.email)
      end

      it 'is downloaded as a JSON file' do
        expect(response.headers['Content-Disposition'])
          .to include("attachment; filename=\"fandex-mes-donnees-#{Date.current.iso8601}.json\"")
      end

      it 'is not cached' do
        expect(response.headers['Cache-Control']).to include('no-store')
      end
    end
  end

  describe 'GET /api/v1/data_export.html' do
    include_context 'with authenticated user'

    before do
      create(:comment, user: user, content: 'Un chef-d’œuvre', visibility: 'public')
      get '/api/v1/data_export.html'
    end

    it_behaves_like 'successful status'

    it 'returns a readable page' do
      expect(response.media_type).to eq('text/html')
    end

    it 'is downloaded as an HTML file' do
      expect(response.headers['Content-Disposition'])
        .to include("attachment; filename=\"fandex-mes-donnees-#{Date.current.iso8601}.html\"")
    end

    it 'shows the personal data of the current user' do
      expect(response.body).to include(user.email)
    end

    it 'shows the values in French' do
      expect(response.body).to include('Public')
    end

    it 'is not cached' do
      expect(response.headers['Cache-Control']).to include('no-store')
    end
  end
end
