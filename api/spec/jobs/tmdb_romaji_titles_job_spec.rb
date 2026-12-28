# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbRomajiTitlesJob do
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:anime) do
    create(:work, work_type: 'anime', title: 'The Dawn of the Witch', tmdb_id: 124_363, original_language: 'ja',
                  alternative_titles: [])
  end

  before do
    romaji = { 'iso_3166_1' => 'JP', 'title' => 'Mahoutsukai Reimeiki', 'type' => 'Romaji' }
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:alternative_titles).with(:tv, 124_363).and_return({ 'results' => [romaji] })
  end

  it 'adds its romaji titles to the work' do
    described_class.perform_now(work_id: anime.id)
    expect(anime.reload.alternative_titles).to eq(['Mahoutsukai Reimeiki'])
  end
end
