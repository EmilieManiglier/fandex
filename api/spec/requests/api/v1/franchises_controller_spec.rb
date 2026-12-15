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

    it 'returns the number of works of each franchise' do
      expect(json_response['franchises'].first['works_count']).to eq(0)
    end
  end

  describe '#GET /api/v1/franchises/:id' do
    let(:franchise) { create(:franchise) }
    let!(:work) { create(:work, franchise: franchise) }

    before do
      create(:franchise_external_id, franchise: franchise, source: 'tmdb', external_id: 119)
      get "/api/v1/franchises/#{franchise.slug}"
    end

    it_behaves_like 'successful status'

    it 'returns the works of the franchise' do
      expect(json_response['works'].pluck('slug')).to eq([work.slug])
    end

    it 'returns the external ids of the franchise' do
      expect(json_response['external_ids']).to eq([{ 'source' => 'tmdb', 'external_id' => 119 }])
    end

    it 'returns not found for an unknown franchise' do
      get '/api/v1/franchises/unknown'
      expect(response).to have_http_status(:not_found)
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

  describe '#POST /api/v1/franchises/:id/works' do
    let(:franchise) { create(:franchise) }
    let(:works) { create_list(:work, 2) }

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      before { post "/api/v1/franchises/#{franchise.slug}/works", params: { work_ids: works.map(&:id) } }

      it_behaves_like 'successful status'

      it 'links the works to the franchise' do
        expect(franchise.works).to match_array(works)
      end

      it 'returns the works of the franchise' do
        expect(json_response['works'].pluck('slug')).to match_array(works.map(&:slug))
      end
    end

    context 'when a work cannot be saved' do
      include_context 'with authenticated admin'

      let(:invalid_work) { create(:work).tap { |work| work.update_column(:season_number, -1) } } # rubocop:disable Rails/SkipsModelValidations

      before do
        post "/api/v1/franchises/#{franchise.slug}/works", params: { work_ids: [works.first.id, invalid_work.id] }
      end

      it 'returns an unprocessable content status' do
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'links none of the works' do
        expect(franchise.works).to be_empty
      end
    end

    context 'when not an admin' do
      before { post "/api/v1/franchises/#{franchise.slug}/works", params: { work_ids: works.map(&:id) } }

      it_behaves_like 'unauthorized status'
    end
  end

  describe '#DELETE /api/v1/franchises/:id/works/:work_slug' do
    let(:franchise) { create(:franchise) }
    let(:work) { create(:work, franchise: franchise) }

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      before { delete "/api/v1/franchises/#{franchise.slug}/works/#{work.slug}" }

      it_behaves_like 'successful status'

      it 'unlinks the work from the franchise' do
        expect(work.reload.franchise).to be_nil
      end

      it 'returns not found for a work of another franchise' do
        delete "/api/v1/franchises/#{franchise.slug}/works/#{create(:work).slug}"
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when not an admin' do
      before { delete "/api/v1/franchises/#{franchise.slug}/works/#{work.slug}" }

      it_behaves_like 'unauthorized status'
    end
  end

  describe '#POST /api/v1/franchises/:id/merge' do
    let(:franchise) { create(:franchise, name: 'Terre du Milieu') }
    let(:source) { create(:franchise, name: 'Le Hobbit') }
    let!(:source_work) { create(:work, franchise: source) }

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      before { post "/api/v1/franchises/#{franchise.slug}/merge", params: { source_slug: source.slug } }

      it_behaves_like 'successful status'

      it 'moves the works of the source franchise' do
        expect(json_response['works'].pluck('slug')).to eq([source_work.slug])
      end

      it 'deletes the source franchise' do
        expect(Franchise.where(id: source.id)).not_to exist
      end

      it 'refuses to merge a franchise with itself' do
        post "/api/v1/franchises/#{franchise.slug}/merge", params: { source_slug: franchise.slug }
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'returns not found for an unknown source franchise' do
        post "/api/v1/franchises/#{franchise.slug}/merge", params: { source_slug: 'unknown' }
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when not an admin' do
      before { post "/api/v1/franchises/#{franchise.slug}/merge", params: { source_slug: source.slug } }

      it_behaves_like 'unauthorized status'
    end
  end
end
