# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Work do
  describe 'franchise of a season' do
    let(:main_work) { create(:work) }

    it 'rejects a franchise on a season' do
      expect(build(:work, parent_work: main_work, season_number: 1, franchise: create(:franchise))).not_to be_valid
    end

    it 'accepts a franchise on a main work' do
      expect(build(:work, franchise: create(:franchise))).to be_valid
    end
  end

  describe 'search columns' do
    let(:work) do
      create(:work, title: 'Le Château Ambulant', slug: 'howl', alternative_titles: ['Hauru no Ugoku Shiro'],
                    synopsis: '<p>Une <strong>jeune</strong> chapelière</p>')
    end

    it 'stores the normalized title' do
      expect(work.search_title).to eq('le chateau ambulant')
    end

    it 'stores the normalized alternative titles' do
      expect(work.search_alternative_titles).to eq('hauru no ugoku shiro')
    end

    it 'stores title, alternative titles, slug and plain text synopsis in the search document' do
      expect(work.search_document).to eq("le chateau ambulant\nhauru no ugoku shiro\nhowl\nune jeune chapeliere")
    end

    it 'stores the normalized slug' do
      work.update!(slug: 'Château-Ambulant')

      expect(work.reload).to have_attributes(search_slug: 'chateau-ambulant')
    end

    it 'fills a missing search column on the next save' do
      described_class.where(id: work.id).update_all(search_slug: nil) # rubocop:disable Rails/SkipsModelValidations
      described_class.find(work.id).update!(status: 'ongoing')

      expect(work.reload.search_slug).to eq('howl')
    end

    it 'refreshes the search document when the synopsis changes' do
      work.update!(synopsis: '<p>Un sortilège</p>')

      expect(work.reload.search_document).to end_with('un sortilege')
    end

    it 'refreshes the search columns when the title changes' do
      work.update!(title: 'Howl’s Moving Castle')

      expect(work.reload.search_title).to eq('howl’s moving castle')
    end

    it 'does not load the synopsis when saving other attributes' do
      reloaded_work = described_class.find(work.id)
      reloaded_work.update!(status: 'ongoing')

      expect(reloaded_work.association(:rich_text_synopsis)).not_to be_loaded
    end
  end

  describe '.search' do
    let!(:it_movie) { create(:work, title: 'It', slug: 'it-movie', synopsis: 'A clown') }
    let!(:bit_movie) { create(:work, title: 'Little Bit', slug: 'little-bit', synopsis: 'It happens') }

    it 'matches titles starting with a short term only' do
      expect(described_class.search('it')).to contain_exactly(it_movie)
    end

    it 'matches anywhere in the document from three characters' do
      expect(described_class.search('bit')).to contain_exactly(bit_movie)
    end

    it 'returns every work for a blank term' do
      expect(described_class.search('  ')).to contain_exactly(it_movie, bit_movie)
    end
  end

  describe 'search by custom slug with accents' do
    let!(:deja_vu) { create(:work, title: 'Another Title', slug: 'déjà-vu', synopsis: nil, alternative_titles: []) }

    it 'finds the work with an unaccented slug' do
      expect(described_class.search('deja-vu')).to contain_exactly(deja_vu)
    end

    it 'finds the work with the accented slug' do
      expect(described_class.search('déjà-vu')).to contain_exactly(deja_vu)
    end

    it 'ranks a slug match with alternative title matches, above synopsis matches' do
      synopsis_match = create(:work, title: 'Synopsis Match', synopsis: 'Un étrange déjà-vu', alternative_titles: [])

      expect(described_class.search('deja-vu').order_by_search_relevance('deja-vu')).to eq([deja_vu, synopsis_match])
    end
  end

  describe '.excluding_hidden_content' do
    let!(:korean_movie) { create(:work, work_type: 'movie', original_language: 'ko') }
    let!(:french_movie) { create(:work, work_type: 'movie', original_language: 'fr') }
    let!(:korean_serie) { create(:work, work_type: 'serie', original_language: 'ko') }
    let!(:indonesian_movie) { create(:work, work_type: 'movie', original_language: 'id') }
    let!(:movie_without_language) { create(:work, work_type: 'movie', original_language: nil) }

    it 'excludes the hidden languages of a work type only' do
      expect(described_class.excluding_hidden_content({ 'movie' => ['ko'] }))
        .to contain_exactly(french_movie, korean_serie, indonesian_movie, movie_without_language)
    end

    it 'groups the other and unknown languages' do
      expect(described_class.excluding_hidden_content({ 'movie' => ['other'] }))
        .to contain_exactly(korean_movie, french_movie, korean_serie)
    end

    it 'excludes a whole work type when all its languages are hidden' do
      expect(described_class.excluding_hidden_content({ 'movie' => described_class::CONTENT_LANGUAGES }))
        .to contain_exactly(korean_serie)
    end

    it 'keeps every work without hidden content' do
      expect(described_class.excluding_hidden_content({})).to contain_exactly(
        korean_movie, french_movie, korean_serie, indonesian_movie, movie_without_language
      )
    end
  end

  describe '.order_by_search_relevance' do
    let!(:prefix_match) { create(:work, title: '100% Wolf: Legend of the Moonstone') }
    let!(:exact_match) { create(:work, title: '100% Wolf') }

    it 'ranks the exact title first even with LIKE wildcards in the term' do
      expect(described_class.search('100% wolf').order_by_search_relevance('100% wolf')).to eq(
        [exact_match, prefix_match]
      )
    end
  end

  describe 'AniList fields' do
    it 'requires a unique AniList id' do
      create(:work, anilist_id: 42)
      expect(build(:work, anilist_id: 42)).not_to be_valid
    end

    it 'includes the AniList rating in the global rating' do
      work = create(:work, tmdb_rating: 6.0)
      work.update!(anilist_rating: 8.0)
      expect(work.reload.global_rating).to eq(7.0)
    end
  end

  describe 'slug generation' do
    it 'reports a missing title instead of failing' do
      expect(build(:work, title: nil, slug: nil)).not_to be_valid
    end
  end

  describe '#tracked_by_seasons?' do
    let(:main_work) { create(:work, work_type: 'serie') }

    it 'is true for a main work with seasons' do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)

      expect(main_work).to be_tracked_by_seasons
    end

    it 'is false for a main work without seasons' do
      expect(main_work).not_to be_tracked_by_seasons
    end

    it 'is false for a season' do
      season = create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)

      expect(season).not_to be_tracked_by_seasons
    end
  end
end
