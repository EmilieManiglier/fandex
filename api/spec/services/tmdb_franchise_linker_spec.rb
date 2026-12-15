# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbFranchiseLinker do
  subject(:franchise) { described_class.call(work: work, client: client) }

  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let(:work) { create(:work, work_type: 'movie', tmdb_id: 120) }
  let(:collection) { { 'id' => 119, 'name' => 'Le Seigneur des anneaux - Saga' } }

  before do
    allow(client).to receive(:movie_details).with(120)
                                            .and_return({ 'id' => 120, 'belongs_to_collection' => collection })
  end

  context 'when the movie belongs to a TMDB collection' do
    it 'links the movie to the franchise of the collection' do
      linked_franchise = franchise
      expect(work.reload.franchise).to eq(linked_franchise)
    end

    it 'returns the franchise of the collection' do
      expect(franchise.external_ids.first.external_id).to eq(119)
    end
  end

  context 'when the movie belongs to no collection' do
    let(:collection) { nil }

    it 'returns nil' do
      expect(franchise).to be_nil
    end
  end

  context 'when the movie already has a franchise' do
    let(:existing_franchise) { create(:franchise) }
    let(:work) { create(:work, work_type: 'movie', tmdb_id: 120, franchise: existing_franchise) }

    it 'keeps the franchise' do
      expect(franchise).to eq(existing_franchise)
    end

    it 'does not request TMDB' do
      franchise
      expect(client).not_to have_received(:movie_details)
    end
  end

  context 'when an admin assigns a franchise during the TMDB request' do
    let!(:admin_franchise) { create(:franchise) }

    before do
      allow(client).to receive(:movie_details).with(120) do
        Work.find(work.id).update!(franchise: admin_franchise)
        { 'id' => 120, 'belongs_to_collection' => collection }
      end
    end

    it 'keeps the franchise chosen by the admin' do
      franchise
      expect(work.reload.franchise).to eq(admin_franchise)
    end

    it 'returns the franchise chosen by the admin' do
      expect(franchise).to eq(admin_franchise)
    end

    it 'does not create the franchise of the collection' do
      expect { franchise }.not_to change(Franchise, :count)
    end
  end

  context 'when no client is given and TMDB is not needed' do
    let(:work) { create(:work, work_type: 'serie', tmdb_id: 120) }

    before { allow(ExternalApis::Tmdb::Client).to receive(:new) }

    it 'does not build a TMDB client' do
      described_class.call(work: work)
      expect(ExternalApis::Tmdb::Client).not_to have_received(:new)
    end
  end

  context 'when the work is not a movie' do
    let(:work) { create(:work, work_type: 'serie', tmdb_id: 120) }

    it 'does not request TMDB' do
      franchise
      expect(client).not_to have_received(:movie_details)
    end
  end
end
