# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkProgress do
  describe 'validations' do
    it 'allows one progression per user and work' do
      progress = create(:work_progress)
      duplicate = build(:work_progress, user: progress.user, work: progress.work)

      expect(duplicate).not_to be_valid
    end

    it 'requires a positive current unit' do
      expect(build(:work_progress, current_unit: -1)).not_to be_valid
    end

    it 'requires an integer current unit' do
      expect(build(:work_progress, current_unit: 1.5)).not_to be_valid
    end

    it 'rejects a current unit above the number of episodes' do
      work = create(:work, work_type: 'anime', episode_count: 12)

      expect(build(:work_progress, work: work, current_unit: 13)).not_to be_valid
    end

    it 'accepts the last chapter' do
      work = create(:work, work_type: 'manhwa', chapter_count: 123)

      expect(build(:work_progress, work: work, current_unit: 123)).to be_valid
    end

    it 'accepts any current unit when the total is unknown' do
      work = create(:work, work_type: 'manga', chapter_count: nil)

      expect(build(:work_progress, work: work, current_unit: 500)).to be_valid
    end

    it 'rejects a movie' do
      expect(build(:work_progress, work: create(:work, work_type: 'movie'))).not_to be_valid
    end
  end

  describe '#percentage' do
    it 'returns the rounded percentage of the work completed' do
      work = create(:work, work_type: 'manga', chapter_count: 123)

      expect(build(:work_progress, work: work, current_unit: 55).percentage).to eq(45)
    end

    it 'returns nil when the total is unknown' do
      work = create(:work, work_type: 'manga', chapter_count: nil)

      expect(build(:work_progress, work: work, current_unit: 55).percentage).to be_nil
    end
  end
end
