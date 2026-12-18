# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Franchise do
  describe '.find_or_create_from_tmdb' do
    let(:collection) do
      { 'id' => 119, 'name' => 'Le Seigneur des anneaux - Saga', 'poster_path' => '/poster.jpg',
        'backdrop_path' => '/backdrop.jpg' }
    end

    it 'returns nil without collection' do
      expect(described_class.find_or_create_from_tmdb(nil)).to be_nil
    end

    context 'when no franchise has the TMDB collection' do
      subject(:franchise) { described_class.find_or_create_from_tmdb(collection) }

      it 'creates a franchise named after the collection' do
        expect(franchise).to have_attributes(name: 'Le Seigneur des anneaux - Saga',
                                             slug: 'le-seigneur-des-anneaux-saga')
      end

      it 'uses the collection images' do
        expect(franchise).to have_attributes(poster: 'https://image.tmdb.org/t/p/w500/poster.jpg',
                                             banner: 'https://image.tmdb.org/t/p/original/backdrop.jpg')
      end

      it 'stores the TMDB collection id' do
        expect(franchise.external_ids.map { |id| [id.source, id.external_id] }).to eq([['tmdb', 119]])
      end
    end

    context 'when the collection name has no latin characters' do
      subject(:franchise) { described_class.find_or_create_from_tmdb(collection.merge('name' => '어나더 레코드 컬렉션')) }

      it 'builds the slug from the TMDB collection id' do
        expect(franchise.slug).to eq('franchise-119')
      end
    end

    context 'when a franchise already has the TMDB collection among others' do
      let!(:existing) { create(:franchise, name: 'Terre du Milieu') }

      before do
        create(:franchise_external_id, franchise: existing, source: 'tmdb', external_id: 121_938)
        create(:franchise_external_id, franchise: existing, source: 'tmdb', external_id: 119)
      end

      it 'returns the existing franchise' do
        expect(described_class.find_or_create_from_tmdb(collection)).to eq(existing)
      end

      it 'does not create a franchise' do
        expect { described_class.find_or_create_from_tmdb(collection) }.not_to change(described_class, :count)
      end
    end
  end

  describe '.find_or_create_from_tmdb with a concurrent import' do
    let!(:concurrent_franchise) { create(:franchise_external_id, source: 'tmdb', external_id: 119).franchise }

    # The concurrent import commits between the first lookup and the creation, which hits the unique index
    before do
      lookups = 0
      allow(described_class).to receive(:tmdb_collection_franchise).and_wrap_original do |original, collection_id|
        (lookups += 1) == 1 ? nil : original.call(collection_id)
      end
      allow(described_class).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique)
    end

    it 'returns the franchise created by the concurrent import' do
      expect(described_class.find_or_create_from_tmdb({ 'id' => 119, 'name' => 'Saga' })).to eq(concurrent_franchise)
    end
  end

  describe '.from_tmdb' do
    let!(:tmdb_franchise) { create(:franchise_external_id, source: 'tmdb').franchise }

    before { create(:franchise) }

    it 'returns the franchises with a TMDB collection' do
      expect(described_class.from_tmdb).to contain_exactly(tmdb_franchise)
    end
  end

  describe 'works_count' do
    let(:franchise) { create(:franchise) }

    it 'counts the works of the franchise' do
      create_list(:work, 2, franchise: franchise)
      expect(franchise.reload.works_count).to eq(2)
    end
  end

  describe '#attach_works!' do
    let(:franchise) { create(:franchise) }
    let(:previous_franchise) { create(:franchise) }
    let(:work) { create(:work) }
    let(:moved_work) { create(:work, franchise: previous_franchise) }
    let(:season) { create(:work, parent_work: create(:work), season_number: 1) }

    before { franchise.attach_works!([work.id, moved_work.id, season.id]) }

    it 'links the main works to the franchise' do
      expect(franchise.works).to contain_exactly(work, moved_work)
    end

    it 'does not link seasons' do
      expect(season.reload.franchise).to be_nil
    end

    it 'updates the works count of the franchise' do
      expect(franchise.reload.works_count).to eq(2)
    end

    it 'updates the works count of the previous franchise' do
      expect(previous_franchise.reload.works_count).to eq(0)
    end
  end

  describe '#absorb!' do
    let(:franchise) { create(:franchise, name: 'Terre du Milieu', description: nil, poster: nil) }
    let(:other) { create(:franchise, name: 'Le Hobbit', description: 'Bilbon', poster: 'https://example.com/hobbit.jpg') }
    let!(:work) { create(:work, franchise: franchise) }
    let!(:other_work) { create(:work, franchise: other) }
    let!(:external_id) { create(:franchise_external_id, franchise: other) }

    context 'with another franchise' do
      before { franchise.absorb!(other) }

      it 'moves the works of the other franchise' do
        expect(franchise.works).to contain_exactly(work, other_work)
      end

      it 'moves the external ids of the other franchise' do
        expect(franchise.external_ids).to contain_exactly(external_id)
      end

      it 'deletes the other franchise' do
        expect(described_class.where(id: other.id)).not_to exist
      end

      it 'fills the blank attributes with the ones of the other franchise' do
        expect(franchise.reload).to have_attributes(description: 'Bilbon', poster: 'https://example.com/hobbit.jpg')
      end

      it 'keeps the filled attributes' do
        expect(franchise.reload.banner).to eq('https://example.com/banner.jpg')
      end

      it 'updates the works count' do
        expect(franchise.reload.works_count).to eq(2)
      end
    end

    it 'refuses to absorb itself' do
      expect { franchise.absorb!(franchise) }.to raise_error(ArgumentError)
    end
  end
end
