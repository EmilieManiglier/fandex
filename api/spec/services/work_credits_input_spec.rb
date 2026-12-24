# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkCreditsInput do
  describe '.cast' do
    it 'reads a JSON string' do
      expect(described_class.cast('[{"name":"Keanu Reeves"}]').first['name']).to eq('Keanu Reeves')
    end

    it 'reads an array of parameters' do
      params = ActionController::Parameters.new(cast_members: [{ name: 'Keanu Reeves' }])
      expect(described_class.cast(params[:cast_members]).first['name']).to eq('Keanu Reeves')
    end

    it 'keeps the TMDB id as an integer' do
      expect(described_class.cast([{ 'id' => '6384', 'name' => 'Keanu Reeves' }]).first['id']).to eq(6384)
    end

    it 'leaves out the id of a person added by hand' do
      expect(described_class.cast([{ 'name' => 'Keanu Reeves' }]).first).not_to have_key('id')
    end

    it 'removes the entries without name' do
      expect(described_class.cast([{ 'name' => ' ', 'character' => 'Neo' }])).to eq([])
    end

    it 'returns nil when nothing is sent' do
      expect(described_class.cast(nil)).to be_nil
    end

    it 'returns nil for an unreadable value' do
      expect(described_class.cast('{not json')).to be_nil
    end
  end

  describe '.keywords' do
    it 'reads a JSON string' do
      expect(described_class.keywords('[" heist ","heist",""]')).to eq(['heist'])
    end

    it 'returns nil when nothing is sent' do
      expect(described_class.keywords(nil)).to be_nil
    end
  end

  describe '.crew' do
    it 'keeps the AniList id of an author' do
      crew = described_class.crew([{ 'anilist_id' => 119_917, 'name' => 'Tatsuki Fujimoto', 'job' => 'author' }])
      expect(crew).to eq([{ 'anilist_id' => 119_917, 'name' => 'Tatsuki Fujimoto', 'original_name' => nil,
                            'job' => 'author' }])
    end

    it 'removes the entries with an unknown job' do
      expect(described_class.crew([{ 'name' => 'Joel Silver', 'job' => 'producer' }])).to eq([])
    end
  end
end
