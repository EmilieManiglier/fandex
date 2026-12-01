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

    it 'escapes LIKE wildcards in the contains pattern' do
      expect(query.contains_pattern).to eq('%100\% wo\_lf%')
    end

    it 'escapes LIKE wildcards in the prefix pattern' do
      expect(query.prefix_pattern).to eq('100\% wo\_lf%')
    end

    it 'keeps the unescaped normalized value' do
      expect(query.normalized).to eq('100% wo_lf')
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
