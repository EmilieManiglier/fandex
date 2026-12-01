# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkSearchColumns do
  describe '.compute' do
    subject(:columns) do
      described_class.compute(title: 'Le Château', slug: 'le-chateau', alternative_titles: ['Hauru', ' ', 'Ōkami'],
                              synopsis: "Une  jeune\nfille")
    end

    it 'normalizes the title' do
      expect(columns[:search_title]).to eq('le chateau')
    end

    it 'separates alternative titles with new lines and drops blank ones' do
      expect(columns[:search_alternative_titles]).to eq("hauru\nokami")
    end

    it 'builds the search document with one field per line' do
      expect(columns[:search_document]).to eq("le chateau\nhauru\nokami\nle-chateau\nune jeune fille")
    end
  end

  describe '.refresh_all' do
    let!(:work) do
      create(:work, title: 'Le Château', slug: 'chateau', alternative_titles: ['Hauru', 'Howl'],
                    synopsis: '<p>Une <strong>jeune</strong> chapelière</p>')
    end
    let!(:expected_columns) { work.reload.attributes.slice(*described_class::COLUMNS.map(&:to_s)) }
    let!(:other_work) { create(:work, title: 'Other') }

    def clear_columns(*works)
      Work.where(id: works.map(&:id)).update_all(search_title: nil, search_alternative_titles: nil, # rubocop:disable Rails/SkipsModelValidations
                                                 search_document: nil)
    end

    it 'computes the same values as the model callback' do
      clear_columns(work)
      described_class.refresh_all

      expect(work.reload.attributes.slice(*described_class::COLUMNS.map(&:to_s))).to eq(expected_columns)
    end

    it 'only processes works without search columns by default' do
      clear_columns(work)

      expect(described_class.refresh_all).to eq(1)
    end

    it 'processes every work when only_missing is false' do
      expect(described_class.refresh_all(only_missing: false)).to eq(Work.count)
    end

    it 'processes works across several batches' do
      stub_const("#{described_class}::BATCH_SIZE", 1)
      clear_columns(work, other_work)

      expect(described_class.refresh_all).to eq(2)
    end
  end
end
