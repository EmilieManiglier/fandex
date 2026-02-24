# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApplicationController do
  describe '#GET /admin.php' do
    subject(:query) { get '/admin.php' }

    context 'when user is not logged in' do
      before { query }

      it 'renders 401 page' do
        expect(response).to be_unauthorized
      end
    end

    context 'when user is not admin' do
      include_context 'with authenticated user'
      before { query }

      it 'renders 401 page' do
        expect(response).to be_unauthorized
      end
    end
  end
end
