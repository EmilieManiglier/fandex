# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PersonSlug do
  describe '.for' do
    it 'parameterizes a romanized name' do
      expect(described_class.for('Zoë Kravitz')).to eq('zoe-kravitz')
    end

    it 'returns nil for a name without latin letters' do
      expect(described_class.for('平野宏樹')).to be_nil
    end
  end
end
