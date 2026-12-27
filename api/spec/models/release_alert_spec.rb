# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReleaseAlert do
  describe 'validations' do
    it 'accepts an upcoming work' do
      expect(build(:release_alert)).to be_valid
    end

    it 'accepts a work released in the future whatever its status' do
      work = create(:work, status: 'ongoing', release_date: 2.days.from_now.to_date)
      expect(build(:release_alert, work: work)).to be_valid
    end

    it 'refuses a work already released' do
      work = create(:work, status: 'finished', release_date: Date.current)
      expect(build(:release_alert, work: work)).not_to be_valid
    end

    it 'refuses a second alert on the same work' do
      alert = create(:release_alert)
      expect(build(:release_alert, user: alert.user, work: alert.work)).not_to be_valid
    end
  end

  describe '.purge_expired' do
    let(:today) { Date.new(2026, 12, 27) }
    let!(:recent) { create(:release_alert) }

    before do
      old_alert = create(:release_alert)
      old_alert.work.update!(release_date: today - described_class::RETENTION_DAYS - 1)
      recent.work.update!(release_date: today - 1)
    end

    it 'deletes the alerts of the works released before the retention' do
      described_class.purge_expired(date: today)
      expect(described_class.all).to contain_exactly(recent)
    end

    it 'returns the number of alerts deleted' do
      expect(described_class.purge_expired(date: today)).to eq(1)
    end
  end

  describe 'deletion' do
    let!(:alert) { create(:release_alert) }

    it 'is deleted along with its user' do
      alert.user.destroy!
      expect(described_class.exists?(alert.id)).to be(false)
    end

    it 'is deleted along with its work' do
      alert.work.destroy!
      expect(described_class.exists?(alert.id)).to be(false)
    end
  end
end
