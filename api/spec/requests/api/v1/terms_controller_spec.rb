# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::TermsController do
  include_context 'with authenticated user'

  let!(:term) { create(:term) }

  before do
    create(:term, version: 'version 2', effective_at: 1.day.from_now)
    create(:term, version: 'version 0', effective_at: 1.day.ago)
  end

  describe '#GET /api/v1/terms' do
    before { get '/api/v1/terms' }

    it_behaves_like 'successful status'

    it_behaves_like 'json content type'

    it 'returns the last effective term version' do
      expect(json_response['version']).to eq(term.version)
    end

    it 'returns the last effective term' do
      expect(json_response).to include_json(version: 1)
    end

    it 'returns the URL of the PDF document' do
      expect(json_response['document_url']).to end_with('blank.pdf')
    end
  end
end
