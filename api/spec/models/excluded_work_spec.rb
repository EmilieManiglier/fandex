# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExcludedWork do
  describe 'validations' do
    before { create(:excluded_work, source: 'tmdb_movie', external_id: 119) }

    it 'rejects an external id already excluded for the same source' do
      expect(build(:excluded_work, source: 'tmdb_movie', external_id: 119)).not_to be_valid
    end

    it 'accepts the same external id for another source' do
      expect(build(:excluded_work, source: 'tmdb_tv', external_id: 119)).to be_valid
    end

    it 'rejects an unknown source' do
      expect(build(:excluded_work, source: 'imdb')).not_to be_valid
    end
  end

  describe '.exclude!' do
    let(:work) { create(:work, work_type: 'movie', tmdb_id: 438_631) }

    it 'excludes the TMDB id of the work for its TMDB type' do
      described_class.exclude!(work)
      expect(described_class.pluck(:source, :external_id)).to eq([['tmdb_movie', 438_631]])
    end

    it 'does not fail for a work already excluded' do
      create(:excluded_work, source: 'tmdb_movie', external_id: 438_631)
      expect { described_class.exclude!(work) }.not_to change(described_class, :count)
    end

    it 'excludes nothing for a work without external id' do
      expect { described_class.exclude!(create(:work, tmdb_id: nil, anilist_id: nil)) }
        .not_to change(described_class, :count)
    end
  end
end
