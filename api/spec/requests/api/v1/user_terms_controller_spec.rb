# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::UserTermsController do
  include_context 'with authenticated user'

  before { create(:term) }

  describe '#GET /api/v1/terms' do
    before { post '/api/v1/user_terms' }

    it_behaves_like 'successful status'

    it_behaves_like 'json content type'

    it 'returns the last effective term version' do
      expect(json_response['status']).to eq('user_terms_accepted')
    end

    context 'when user already accepts terms' do
      it 'returns 422' do
        post '/api/v1/user_terms'
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end
end
