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
  end
end
