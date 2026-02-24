# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Term do
  it 'is invalid without attributes' do
    expect(described_class.new).not_to be_valid
  end

  it 'is valid with valid attributes' do
    expect(described_class.new(version: '1', effective_at: Time.zone.now)).to be_valid
  end

  it 'has valid factory' do
    expect(build(:term)).to be_valid
  end

  context 'when using scopes' do
    describe '.effective_prior' do
      it 'returns terms effective prior to given date' do
        term1 = create(:term, version: '1', effective_at: 10.days.ago)
        term2 = create(:term, version: '2', effective_at: 5.days.ago)
        create(:term, version: '3', effective_at: 1.day.from_now)

        results = described_class.effective_prior(2.days.ago)
        expect(results).to eq([term1, term2])
      end
    end
  end

  describe '#self.latest_version' do
    it 'returns the latest effective term' do
      create(:term, version: '1', effective_at: 2.days.ago)
      term2 = create(:term, version: '2', effective_at: 1.day.ago)
      create(:term, version: '3', effective_at: 3.days.from_now)

      expect(described_class.latest_version).to eq(term2)
    end

    it 'returns nil if no effective terms' do
      create(:term, version: '1', effective_at: 1.day.from_now)
      expect(described_class.latest_version).to be_nil
    end
  end
end
