# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkSearchPeople do
  describe '.document' do
    it 'normalizes the names of the cast and crew, one per line' do
      document = described_class.document(cast_members: [{ 'name' => 'Zoë Kravitz' }],
                                          crew_members: [{ 'name' => 'Matt Reeves' }])
      expect(document.lines(chomp: true)).to include('zoe kravitz', 'matt reeves')
    end

    it 'adds the original names' do
      document = described_class.document(cast_members: [],
                                          crew_members: [{ 'name' => 'Hiroki Hirano', 'original_name' => '平野宏樹' }])
      expect(document.lines(chomp: true)).to include('平野宏樹')
    end

    it 'adds the reversed two word names' do
      document = described_class.document(cast_members: [{ 'name' => 'Kohara Konomi' }], crew_members: [])
      expect(document.lines(chomp: true)).to include('konomi kohara')
    end

    it 'returns nil without anyone' do
      expect(described_class.document(cast_members: [], crew_members: [])).to be_nil
    end
  end
end
