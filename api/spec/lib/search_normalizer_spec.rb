# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SearchNormalizer do
  describe '.normalize' do
    it 'lowercases and removes accents' do
      expect(described_class.normalize('Pokémon À LA Fenêtre')).to eq('pokemon a la fenetre')
    end

    it 'expands ligatures' do
      expect(described_class.normalize('Œuvre Ætérnelle Straße')).to eq('oeuvre aeternelle strasse')
    end

    it 'keeps non-latin scripts' do
      expect(described_class.normalize('ワンピース 어느날')).to eq('ワンピース 어느날')
    end

    it 'removes accents of greek and cyrillic letters' do
      expect(described_class.normalize('Ἀθῆναι Йод')).to eq('αθηναι иод')
    end

    it 'converts compatibility characters' do
      expect(described_class.normalize('ＯＮＥ ｐｉｅｃｅ')).to eq('one piece')
    end

    it 'squishes whitespaces' do
      expect(described_class.normalize("  One \n  Piece ")).to eq('one piece')
    end

    it 'replaces punctuation with spaces' do
      expect(described_class.normalize('Crazy, Stupid, Love.')).to eq('crazy stupid love')
    end

    it 'replaces ampersands with "and"' do
      expect(described_class.normalize('Fast & Furious')).to eq('fast and furious')
    end

    it 'returns an empty string for blank values' do
      expect(described_class.normalize(nil)).to eq('')
    end
  end
end
