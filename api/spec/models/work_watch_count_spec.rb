# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkWatchCount do
  let(:user) { create(:user) }
  let(:work) { create(:work) }

  describe 'validations' do
    it 'requires a count of at least 1' do
      expect(build(:work_watch_count, count: 0)).not_to be_valid
    end

    it 'limits the count' do
      expect(build(:work_watch_count, count: described_class::MAX_COUNT + 1)).not_to be_valid
    end
  end

  describe '.track' do
    it 'creates the count' do
      described_class.track(user: user, work: work, count: 2)
      expect(user.work_watch_counts.find_by(work: work).count).to eq(2)
    end

    it 'updates an existing count' do
      create(:work_watch_count, user: user, work: work, count: 2)
      described_class.track(user: user, work: work, count: 4)
      expect(user.work_watch_counts.find_by(work: work).count).to eq(4)
    end

    it 'returns the errors of an invalid count' do
      expect(described_class.track(user: user, work: work, count: 0).errors).not_to be_empty
    end
  end

  describe '.count_for' do
    it 'returns the saved count' do
      create(:work_watch_count, user: user, work: work, count: 3)
      expect(described_class.count_for(user: user, work: work, watched: false)).to eq(3)
    end

    it 'returns 1 for a watched work without saved count' do
      expect(described_class.count_for(user: user, work: work, watched: true)).to eq(1)
    end

    it 'returns nil for a work never watched' do
      expect(described_class.count_for(user: user, work: work, watched: false)).to be_nil
    end

    it 'returns nil without user' do
      expect(described_class.count_for(user: nil, work: work, watched: true)).to be_nil
    end
  end
end
