# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbRomajiTitlesBackfill do
  let(:backfill) { described_class.new }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:anime) do
    create(:work, work_type: 'anime', title: 'The Dawn of the Witch', tmdb_id: 124_363, original_language: 'ja',
                  alternative_titles: ['魔法使い黎明期'])
  end

  before do
    romaji = { 'iso_3166_1' => 'JP', 'title' => 'Mahoutsukai Reimeiki', 'type' => 'Romaji' }
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:alternative_titles).with(:tv, 124_363).and_return({ 'results' => [romaji] })
    allow(backfill).to receive(:sleep)
  end

  it 'adds their romaji titles to the Japanese works' do
    backfill.call
    expect(anime.reload.alternative_titles).to eq(['魔法使い黎明期', 'Mahoutsukai Reimeiki'])
  end
end
