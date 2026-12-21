# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Notification do
  describe 'validations' do
    let(:notification) { create(:notification) }

    it 'refuses a second notification of the same release to the same user' do
      duplicate = build(:notification, user: notification.user, work: notification.work)
      expect(duplicate).not_to be_valid
    end

    it 'requires a release date' do
      expect(build(:notification, released_on: nil)).not_to be_valid
    end
  end

  describe '#mark_as_read!' do
    it 'marks an unread notification as read' do
      notification = create(:notification)
      notification.mark_as_read!
      expect(notification.reload).to be_read
    end

    it 'keeps the time a notification was first read' do
      notification = create(:notification, read_at: 2.days.ago.change(usec: 0))
      expect { notification.mark_as_read! }.not_to(change { notification.reload.read_at })
    end
  end

  describe '#poster_url' do
    let(:main_work) { create(:work, work_type: 'serie', poster: 'https://example.com/main.jpg') }
    let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, poster: season_poster) }
    let(:season_poster) { nil }

    it 'falls back on the poster of the main work for a season without poster' do
      expect(build(:notification, work: season).poster_url).to eq('https://example.com/main.jpg')
    end

    context 'with a season poster' do
      let(:season_poster) { 'https://example.com/season.jpg' }

      it 'uses the poster of the season' do
        expect(build(:notification, work: season).poster_url).to eq('https://example.com/season.jpg')
      end
    end
  end

  describe '.purge_expired' do
    let!(:recent) { create(:notification, created_at: 29.days.ago) }

    before { create(:notification, :read, created_at: 31.days.ago) }

    it 'deletes the notifications older than the retention' do
      described_class.purge_expired
      expect(described_class.all).to contain_exactly(recent)
    end

    it 'deletes the unread ones too' do
      create(:notification, created_at: 31.days.ago)
      expect(described_class.purge_expired).to eq(2)
    end
  end

  describe 'deletion' do
    let!(:notification) { create(:notification) }

    it 'is deleted along with its user' do
      notification.user.destroy!
      expect(described_class.exists?(notification.id)).to be(false)
    end

    it 'is deleted along with its work' do
      notification.work.destroy!
      expect(described_class.exists?(notification.id)).to be(false)
    end
  end
end
