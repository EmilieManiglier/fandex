# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalWorkSearch do
  subject(:results) { described_class.call(query: 'solo', work_type: work_type) }

  let(:tmdb_client) { instance_double(ExternalApis::Tmdb::Client) }
  let(:anilist_client) { instance_double(ExternalApis::Anilist::Client) }
  let(:media) do
    { 'id' => 105_398, 'title' => { 'english' => 'Solo Leveling' }, 'countryOfOrigin' => 'KR',
      'genres' => ['Action', 'Psychological'], 'averageScore' => 84 }
  end

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(tmdb_client)
    allow(ExternalApis::Anilist::Client).to receive(:new).and_return(anilist_client)
    tmdb_show = { 'id' => 127_532, 'name' => 'Solo Leveling', 'original_name' => '俺だけレベルアップな件',
                  'genre_ids' => [16], 'origin_country' => ['JP'], 'vote_average' => 8.2 }
    allow(tmdb_client).to receive_messages(search_movies: { 'results' => [] }, search_tv: { 'results' => [tmdb_show] })
    allow(anilist_client).to receive(:search_manga).and_return([media])
  end

  context 'with a movie' do
    let(:work_type) { 'movie' }

    it 'searches the movies on TMDB' do
      results
      expect(tmdb_client).to have_received(:search_movies).with('solo')
    end
  end

  context 'with a movie without French translation' do
    let(:work_type) { 'movie' }

    before do
      korean_movie = { 'id' => 1_691_865, 'title' => '신병 더 무비', 'original_title' => '신병 더 무비' }
      allow(tmdb_client).to receive(:search_movies).and_return({ 'results' => [korean_movie] })
      allow(tmdb_client).to receive(:english_title).with(:movie, 1_691_865).and_return('New Recruit')
    end

    it 'prefills the English title' do
      expect(results.first).to include(title: 'New Recruit', alternative_titles: ['신병 더 무비'])
    end

    it 'prefills the original title when TMDB fails to return the English one' do
      allow(tmdb_client).to receive(:english_title).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
      expect(results.first[:title]).to eq('신병 더 무비')
    end
  end

  context 'with a serie' do
    let(:work_type) { 'serie' }

    it 'keeps the work type chosen by the admin' do
      expect(results.first[:work_type]).to eq('serie')
    end
  end

  context 'with an anime' do
    let(:work_type) { 'anime' }
    let!(:animation) { Genre.create!(name: 'Animation', tmdb_id: 16) }

    it 'searches the TV shows on TMDB' do
      results
      expect(tmdb_client).to have_received(:search_tv).with('solo')
    end

    it 'returns the TMDB attributes' do
      expect(results.first).to include(title: 'Solo Leveling', tmdb_id: 127_532, tmdb_rating: 8.2, source: 'tmdb')
    end

    it 'converts the TMDB genres to local genres' do
      expect(results.first[:genre_ids]).to eq([animation.id])
    end

    it 'does not return the TMDB internal attributes' do
      expect(results.first).not_to include(:tmdb_genre_ids, :global_rating)
    end

    it 'flags a work already in the catalog' do
      create(:work, work_type: 'anime', slug: 'solo-leveling-anime', tmdb_id: 127_532)
      expect(results.first[:existing_work_slug]).to eq('solo-leveling-anime')
    end

    it 'does not flag a movie sharing the TMDB id of the show' do
      create(:work, work_type: 'movie', tmdb_id: 127_532)
      expect(results.first[:existing_work_slug]).to be_nil
    end
  end

  context 'with a manhwa' do
    let(:work_type) { 'manhwa' }
    let!(:action) { Genre.create!(name: 'Action') }

    it 'searches every country on AniList' do
      results
      expect(anilist_client).to have_received(:search_manga).with('solo', limit: described_class::ANILIST_FETCH_LIMIT)
    end

    it 'searches without retry so the admin is not kept waiting' do
      results
      expect(ExternalApis::Anilist::Client).to have_received(:new).with(retries: 0)
    end

    it 'returns the AniList attributes' do
      expect(results.first).to include(title: 'Solo Leveling', anilist_id: 105_398, anilist_rating: 8.4)
    end

    it 'converts the known genres to local genres' do
      expect(results.first[:genre_ids]).to eq([action.id])
    end

    it 'proposes the unknown genres as custom genres' do
      expect(results.first[:custom_genres]).to eq(['Psychologique'])
    end

    it 'does not flag a new work' do
      expect(results.first[:existing_work_slug]).to be_nil
    end

    it 'flags a work already in the catalog' do
      create(:work, slug: 'solo-leveling', anilist_id: 105_398)
      expect(results.first[:existing_work_slug]).to eq('solo-leveling')
    end
  end

  context 'with a manga' do
    let(:work_type) { 'manga' }

    it 'returns a manhwa found while searching a manga' do
      expect(results.first[:work_type]).to eq('manhwa')
    end

    context 'when AniList returns works from other countries' do
      before do
        manhua = media.merge('id' => 1, 'countryOfOrigin' => 'CN')
        japanese_media = Array.new(described_class::LIMIT) do |index|
          media.merge('id' => index + 2, 'countryOfOrigin' => 'JP')
        end
        allow(anilist_client).to receive(:search_manga).and_return([manhua, media, *japanese_media])
      end

      it 'keeps only the japanese and korean works' do
        expect(results.pluck(:anilist_id)).not_to include(1)
      end

      it 'returns at most the result limit' do
        expect(results.size).to eq(described_class::LIMIT)
      end
    end
  end

  context 'when the external API fails' do
    let(:work_type) { 'manga' }

    before { allow(anilist_client).to receive(:search_manga).and_raise(ExternalApis::Anilist::AnilistError, 'Down') }

    it 'raises a search error' do
      expect { results }.to raise_error(described_class::SearchError, 'Down')
    end
  end

  context 'with an unknown work type' do
    let(:work_type) { 'book' }

    it 'raises an argument error' do
      expect { results }.to raise_error(ArgumentError)
    end
  end
end
