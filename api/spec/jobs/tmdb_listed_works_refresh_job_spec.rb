# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbListedWorksRefreshJob do
  before { allow(TmdbListedWorksRefresh).to receive(:call).and_return({ refreshed: 2, failed: 0 }) }

  it 'refreshes the listed works with the given limit' do
    described_class.perform_now(limit: 50)
    expect(TmdbListedWorksRefresh).to have_received(:call).with(limit: 50)
  end

  it 'returns the results of the refresh' do
    expect(described_class.perform_now).to eq({ refreshed: 2, failed: 0 })
  end
end
