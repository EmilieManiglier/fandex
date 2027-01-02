# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PublicCache do
  include_context 'with public cache'

  let!(:work) { create(:work) }
  let(:builds) { [] }

  def fetch_value(value)
    described_class.fetch('key') { value }
  end

  def fetch_count
    described_class.fetch('key') do
      builds << :built
      { count: builds.size }
    end
  end

  describe '.fetch' do
    it 'returns the block result as JSON' do
      expect(fetch_count).to eq('{"count":1}')
    end

    it 'builds the value once for the same catalogue' do
      2.times { fetch_count }
      expect(builds.size).to eq(1)
    end

    it 'builds the value again once a work is saved and the version expired' do
      fetch_count
      work.update!(title: 'Renamed')
      travel(described_class::VERSION_EXPIRES_IN + 1.second)
      expect(fetch_count).to eq('{"count":2}')
    end

    it 'builds the value again once a work is deleted and the version expired' do
      fetch_count
      work.destroy!
      travel(described_class::VERSION_EXPIRES_IN + 1.second)
      expect(fetch_count).to eq('{"count":2}')
    end

    it 'keeps the value while the version is kept, even once a work is saved' do
      fetch_count
      work.update!(title: 'Renamed')
      expect(fetch_count).to eq('{"count":1}')
    end

    it 'keeps a JSON string as is' do
      expect(fetch_value('[]')).to eq('[]')
    end

    it 'does not cache a nil result' do
      fetch_value(nil)
      expect(fetch_value('found')).to eq('found')
    end
  end
end
