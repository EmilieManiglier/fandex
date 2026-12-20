# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::UserTermsController do
  include_context 'with authenticated user'

  before { create(:term) }

  describe '#POST /api/v1/user_terms' do
    before { post '/api/v1/user_terms' }

    it_behaves_like 'created status'

    it_behaves_like 'json content type'

    it 'returns the acceptance status' do
      expect(json_response['status']).to eq('user_terms_accepted')
    end

    context 'when user already accepts terms' do
      it 'returns 422' do
        post '/api/v1/user_terms'
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe '#POST /api/v1/user_terms when no terms are in effect' do
    before do
      Term.update_all(effective_at: 1.day.from_now) # rubocop:disable Rails/SkipsModelValidations
      post '/api/v1/user_terms'
    end

    it_behaves_like 'not_found status'
  end

  describe '#POST /api/v1/user_terms when user is not signed in' do
    before do
      sign_out(user)
      post '/api/v1/user_terms'
    end

    it_behaves_like 'unauthorized status'
  end
end
