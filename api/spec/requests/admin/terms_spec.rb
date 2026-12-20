# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Terms' do
  before { sign_in(create(:admin_user)) }

  describe 'POST /admin/terms' do
    before do
      post '/admin/terms', params: {
        term: {
          version: 2,
          effective_at: Time.zone.today,
          document: fixture_file_upload('blank.pdf', 'application/pdf')
        }
      }, as: :html
    end

    it 'creates the terms version' do
      expect(Term.find_by(version: 2)).to be_present
    end

    it 'attaches the PDF document' do
      expect(Term.find_by(version: 2).document).to be_attached
    end
  end

  describe 'POST /admin/terms without a PDF document' do
    before do
      post '/admin/terms', params: {
        term: {
          version: 2,
          effective_at: Time.zone.today,
          document: fixture_file_upload('test_image.png', 'image/png')
        }
      }, as: :html
    end

    it 'does not create the terms version' do
      expect(Term.find_by(version: 2)).to be_nil
    end
  end

  describe 'GET /admin/terms' do
    before do
      create(:term)
      get '/admin/terms'
    end

    it 'lists the terms versions' do
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /admin/terms/new' do
    before { get '/admin/terms/new' }

    it 'shows the form' do
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /admin/terms/:id' do
    before { get "/admin/terms/#{create(:term).id}" }

    it 'shows the terms version' do
      expect(response).to have_http_status(:ok)
    end
  end

  # Accepted versions are kept as a proof of consent
  describe 'DELETE /admin/terms/:id' do
    let!(:term) { create(:term) }

    before { delete "/admin/terms/#{term.id}" }

    it 'does not delete the terms version' do
      expect(Term.exists?(term.id)).to be true
    end
  end
end
