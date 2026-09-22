# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::FranchisesController do
  describe '#GET /api/v1/franchises' do
    let!(:franchise) { create(:franchise, name: 'Star Wars') }

    before { get '/api/v1/franchises' }

    it_behaves_like 'successful status'

    it 'returns franchises ordered by name' do
      expect(json_response['franchises'].first['slug']).to eq(franchise.slug)
    end

    it 'returns pagination metadata' do
      expect(json_response['meta']).to include('page' => 1, 'limit' => 20, 'count' => 1)
    end

    it 'filters franchises by name' do
      create(:franchise, name: 'Marvel')

      get '/api/v1/franchises', params: { search: 'star' }

      expect(json_response['franchises'].pluck('slug')).to contain_exactly(franchise.slug)
    end

    it 'sorts franchises by name in descending order' do
      other_franchise = create(:franchise, name: 'Marvel')

      get '/api/v1/franchises', params: { sort_by: 'name', sort_order: 'desc' }

      expect(json_response['franchises'].pluck('slug')).to eq([franchise.slug, other_franchise.slug])
    end
  end

  describe '#POST /api/v1/franchises' do
    let(:params) { { name: 'Marvel Cinematic Universe', description: 'Superheroes' } }

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      before { post '/api/v1/franchises', params: params }

      it_behaves_like 'created status'

      it 'creates a franchise' do
        expect(Franchise.where(slug: 'marvel-cinematic-universe')).to exist
      end
    end

    context 'when not an admin' do
      before { post '/api/v1/franchises', params: params }

      it_behaves_like 'unauthorized status'
    end
  end

  describe '#PATCH /api/v1/franchises/:id' do
    let(:franchise) { create(:franchise) }

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      before { patch "/api/v1/franchises/#{franchise.slug}", params: { name: 'Updated franchise' } }

      it_behaves_like 'successful status'

      it 'updates the franchise' do
        expect(franchise.reload.name).to eq('Updated franchise')
      end
    end

    context 'when not an admin' do
      before { patch "/api/v1/franchises/#{franchise.slug}", params: { name: 'Updated franchise' } }

      it_behaves_like 'unauthorized status'
    end
  end

  describe '#DELETE /api/v1/franchises/:id' do
    let!(:franchise) { create(:franchise) }

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      let(:work) { create(:work, franchise: franchise) }

      before do
        work
        delete "/api/v1/franchises/#{franchise.slug}"
      end

      it_behaves_like 'no_content status'

      it 'deletes the franchise' do
        expect(Franchise.where(id: franchise.id)).not_to exist
      end

      it 'keeps the works associated with the franchise' do
        expect(work.reload.franchise).to be_nil
      end
    end

    context 'when not an admin' do
      before { delete "/api/v1/franchises/#{franchise.slug}" }

      it_behaves_like 'unauthorized status'
    end
  end
end
