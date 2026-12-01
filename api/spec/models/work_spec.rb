# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Work do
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

  describe '.order_by_search_relevance' do
    let!(:prefix_match) { create(:work, title: '100% Wolf: Legend of the Moonstone') }
    let!(:exact_match) { create(:work, title: '100% Wolf') }

    it 'ranks the exact title first even with LIKE wildcards in the term' do
      expect(described_class.search('100% wolf').order_by_search_relevance('100% wolf')).to eq(
        [exact_match, prefix_match]
      )
    end
  end
end
