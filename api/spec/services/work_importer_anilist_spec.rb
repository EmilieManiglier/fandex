# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkImporter do
  describe 'AniList import' do
    subject(:results) { importer.call }

    let(:client) { instance_double(ExternalApis::Anilist::Client) }
    let(:importer) { described_class.new(source: :anilist, work_type: :manhwa, update_existing: true, **options) }
    let(:options) { { pages: 2 } }
    let(:media) do
      {
        'id' => 105_398,
        'title' => { 'english' => 'Solo Leveling', 'romaji' => 'Na Honjaman Level Up' },
        'status' => 'FINISHED',
        'countryOfOrigin' => 'KR',
        'genres' => ['Action', 'Fantasy'],
        'averageScore' => 84
      }
    end
    let(:page) { { 'pageInfo' => { 'hasNextPage' => true }, 'media' => [media] } }

    before do
      allow(ExternalApis::Anilist::Client).to receive(:new).and_return(client)
      allow(client).to receive(:popular_manga).and_return(page)
      allow(importer).to receive(:sleep)
    end

    it 'requests the popular works of the country matching the work type' do
      results
      expect(client).to have_received(:popular_manga).with(country: 'KR', page: 1).once
    end

    it 'requests every page of the batch' do
      results
      expect(client).to have_received(:popular_manga).twice
    end

    it 'schedules the next page when AniList has more results' do
      expect(results[:next_page]).to eq(3)
    end

    it 'creates the work once' do
      expect { results }.to change(Work.anilist, :count).by(1)
    end

    it 'updates the work already imported on the following pages' do
      expect(results[:updated]).to eq(1)
    end

    it 'assigns the translated genres' do
      results
      expect(Work.find_by(anilist_id: 105_398).genres.pluck(:name)).to contain_exactly('Action', 'Fantastique')
    end

    it 'reuses an existing genre with the same name' do
      genre = Genre.create!(name: 'Action', tmdb_id: 28)
      results
      expect(Work.find_by(anilist_id: 105_398).genres).to include(genre)
    end

    it 'includes the AniList score in the global rating' do
      results
      expect(Work.find_by(anilist_id: 105_398).global_rating).to eq(8.4)
    end

    it 'flags a similar manual work as a potential duplicate' do
      create(:work, title: 'Solo Leveling', work_type: 'manhwa', source: 'manual')
      expect { results }.to change(WorkDuplicate, :count).by(1)
    end

    context 'when an admin edited the authors of the work' do
      before do
        create(:work, work_type: 'manhwa', source: 'anilist', anilist_id: 105_398, credits_edited_at: 1.day.ago,
                      crew_members: [{ 'name' => 'Chugong', 'job' => 'author' }])
        media['staff'] = { 'edges' => [{ 'role' => 'Art', 'node' => { 'id' => 2, 'name' => { 'full' => 'Other' } } }] }
      end

      it 'keeps them' do
        results
        expect(Work.find_by(anilist_id: 105_398).crew_members).to eq([{ 'name' => 'Chugong', 'job' => 'author' }])
      end
    end

    context 'when an admin edited the keywords of the work' do
      before do
        create(:work, work_type: 'manhwa', source: 'anilist', anilist_id: 105_398, keywords_edited_at: 1.day.ago,
                      keywords: ['Edited'])
        media['tags'] = [{ 'name' => 'Dungeon', 'rank' => 90, 'isMediaSpoiler' => false, 'isAdult' => false }]
      end

      it 'keeps them' do
        results
        expect(Work.find_by(anilist_id: 105_398).keywords).to eq(['Edited'])
      end
    end

    context 'when AniList has no more pages' do
      let(:page) { { 'pageInfo' => { 'hasNextPage' => false }, 'media' => [media] } }

      it 'stops requesting pages' do
        results
        expect(client).to have_received(:popular_manga).once
      end

      it 'does not schedule a continuation' do
        expect(results[:next_page]).to be_nil
      end
    end

    context 'when resuming an import' do
      let(:options) { { pages: 1, page_start: 5 } }

      it 'continues from the requested page' do
        results
        expect(client).to have_received(:popular_manga).with(country: 'KR', page: 5).once
      end
    end

    context 'when existing works must not be updated' do
      let(:importer) { described_class.new(source: :anilist, work_type: :manhwa, pages: 1) }

      it 'skips the already imported work' do
        create(:work, anilist_id: 105_398, work_type: 'manhwa', source: 'anilist')
        expect(results[:skipped]).to eq(1)
      end
    end

    context 'when the work was excluded by an admin' do
      before { create(:excluded_work, source: 'anilist', external_id: 105_398) }

      it 'does not import it again' do
        expect { results }.not_to change(Work, :count)
      end
    end

    context 'when a work is invalid' do
      before { media['title'] = {} }

      it 'reports the error' do
        expect(results[:errors].first[:anilist_id]).to eq(105_398)
      end
    end
  end
end
