# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReleaseNotificationJob do
  before do
    allow(ReleaseNotifier).to receive(:call).and_return({ notified: 3, emailed: 1 })
    allow(Notification).to receive(:purge_expired).and_return(2)
    allow(ReleaseAlert).to receive(:purge_expired).and_return(1)
  end

  it 'notifies the releases' do
    described_class.perform_now
    expect(ReleaseNotifier).to have_received(:call)
  end

  it 'deletes the expired notifications' do
    described_class.perform_now
    expect(Notification).to have_received(:purge_expired)
  end

  it 'deletes the expired release alerts' do
    described_class.perform_now
    expect(ReleaseAlert).to have_received(:purge_expired)
  end

  it 'returns the results of the notifier and of the purges' do
    expect(described_class.perform_now).to eq({ notified: 3, emailed: 1, purged: 2, purged_alerts: 1 })
  end
end
