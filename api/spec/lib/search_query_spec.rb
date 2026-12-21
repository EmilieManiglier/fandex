# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SearchQuery do
  describe '#normalized' do
    it 'normalizes the term' do
      expect(described_class.new('  Pokémon  ').normalized).to eq('pokemon')
    end

    it 'truncates long terms' do
      expect(described_class.new('a' * 10_000).length).to eq(described_class::MAX_LENGTH)
    end

    it 'handles nil' do
      expect(described_class.new(nil)).to be_blank
    end
  end

  describe '#short?' do
    it 'is true below the trigram length' do
      expect(described_class.new('it')).to be_short
    end

    it 'is false from the trigram length' do
      expect(described_class.new('one')).not_to be_short
    end
  end

  describe 'patterns' do
    let(:query) { described_class.new('100% Wo_lf') }

    it 'drops LIKE wildcards from the contains pattern' do
      expect(query.contains_pattern).to eq('%100 wo lf%')
    end

    it 'drops LIKE wildcards from the prefix pattern' do
      expect(query.prefix_pattern).to eq('100 wo lf%')
    end
  end

  describe '#words' do
    it 'splits the normalized term into unique words' do
      expect(described_class.new('Spy x Family, spy').words).to eq(['spy', 'x', 'family'])
    end
  end

  describe '#indexed_words' do
    it 'keeps the words long enough for the trigram index' do
      expect(described_class.new('Spy x Family').indexed_words).to eq(['spy', 'family'])
    end
  end

  describe '#all_words_condition' do
    it 'requires every word in the column' do
      expect(described_class.new('spy family').all_words_condition('works.search_title'))
        .to eq("works.search_title LIKE '%spy%' AND works.search_title LIKE '%family%'")
    end

    it 'only requires the given words' do
      expect(described_class.new('spy x').all_words_condition('works.search_title', only: ['spy']))
        .to eq("works.search_title LIKE '%spy%'")
    end

    it 'rejects an unknown column' do
      expect { described_class.new('spy').all_words_condition('users.email') }.to raise_error(ArgumentError)
    end
  end

  describe '.wrap' do
    it 'returns the same instance for a query' do
      query = described_class.new('one')

      expect(described_class.wrap(query)).to be(query)
    end

    it 'builds a query from a string' do
      expect(described_class.wrap('One').normalized).to eq('one')
    end
  end
end
