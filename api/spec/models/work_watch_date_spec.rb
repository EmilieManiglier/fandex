# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkWatchDate do
  describe 'validations' do
    it 'accepts a year alone' do
      expect(build(:work_watch_date, year: 2015)).to be_valid
    end

    it 'accepts a year and a month' do
      expect(build(:work_watch_date, year: 2015, month: 6)).to be_valid
    end

    it 'accepts a complete date' do
      expect(build(:work_watch_date, year: 2016, month: 2, day: 29)).to be_valid
    end

    it 'allows one watch date per user and work' do
      watch_date = create(:work_watch_date)

      expect(build(:work_watch_date, user: watch_date.user, work: watch_date.work)).not_to be_valid
    end

    it 'requires a year' do
      expect(build(:work_watch_date, year: nil)).not_to be_valid
    end

    it 'rejects a year before 1900' do
      expect(build(:work_watch_date, year: 1899)).not_to be_valid
    end

    it 'rejects a month above 12' do
      expect(build(:work_watch_date, month: 13)).not_to be_valid
    end

    it 'rejects a day without month' do
      expect(build(:work_watch_date, day: 3)).not_to be_valid
    end

    it 'rejects a day that does not exist in the month' do
      expect(build(:work_watch_date, year: 2015, month: 2, day: 29)).not_to be_valid
    end

    context 'when compared with today' do
      before { travel_to Time.zone.local(2026, 6, 15, 12) }

      it 'accepts tomorrow, for the users whose time zone is ahead' do
        expect(build(:work_watch_date, year: 2026, month: 6, day: 16)).to be_valid
      end

      it 'rejects a date after tomorrow' do
        expect(build(:work_watch_date, year: 2026, month: 6, day: 17)).not_to be_valid
      end

      it 'rejects a month in the future' do
        expect(build(:work_watch_date, year: 2026, month: 7)).not_to be_valid
      end

      it 'rejects a year in the future' do
        expect(build(:work_watch_date, year: 2027)).not_to be_valid
      end

      it 'accepts the current year' do
        expect(build(:work_watch_date, year: 2026)).to be_valid
      end
    end
  end

  describe '.summary_for' do
    let(:watch_date) { create(:work_watch_date, year: 2018, month: 4) }

    it 'returns the watch date of the user' do
      expect(described_class.summary_for(user: watch_date.user, work: watch_date.work))
        .to eq(year: 2018, month: 4, day: nil)
    end

    it 'returns nil without watch date' do
      expect(described_class.summary_for(user: create(:user), work: watch_date.work)).to be_nil
    end

    it 'returns nil without user' do
      expect(described_class.summary_for(user: nil, work: watch_date.work)).to be_nil
    end
  end

  describe '.track' do
    let(:user) { create(:user) }
    let(:work) { create(:work) }

    it 'creates the watch date' do
      described_class.track(user: user, work: work, year: 2020, month: 5)

      expect(user.work_watch_dates.find_by(work: work)).to have_attributes(year: 2020, month: 5, day: nil)
    end

    it 'updates the existing watch date without duplicating it' do
      create(:work_watch_date, user: user, work: work, year: 2010)
      described_class.track(user: user, work: work, year: 2011)

      expect(user.work_watch_dates.where(work: work).pluck(:year)).to eq([2011])
    end

    it 'clears the month and the day when they are blank' do
      create(:work_watch_date, user: user, work: work, year: 2010, month: 3, day: 4)
      described_class.track(user: user, work: work, year: 2010, month: '', day: '')

      expect(user.work_watch_dates.find_by(work: work)).to have_attributes(month: nil, day: nil)
    end

    it 'returns the errors of an invalid watch date' do
      watch_date = described_class.track(user: user, work: work, year: 2010, month: 2, day: 30)

      expect(watch_date.errors[:day]).to be_present
    end
  end
end
