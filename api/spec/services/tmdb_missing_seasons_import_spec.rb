# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbMissingSeasonsImport do
  subject(:imported_count) { import.call }

  let(:import) { described_class.new }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:show) { create(:work, title: 'Dark', work_type: 'serie', tmdb_id: 70_523) }

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:tv_details).with(70_523)
                                         .and_return({ 'seasons' => [{ 'season_number' => 1, 'episode_count' => 10 }] })
    allow(import).to receive(:sleep)
  end

  it 'counts the shows that got seasons' do
    expect(imported_count).to eq(1)
  end

  it 'imports the seasons of a show without any' do
    imported_count
    expect(show.seasons.pluck(:season_number, :episode_count)).to eq([[1, 10]])
  end

  it 'does not request the shows that already have seasons' do
    other_show = create(:work, work_type: 'serie', tmdb_id: 1399)
    create(:work, work_type: 'serie', parent_work: other_show, season_number: 1)
    imported_count
    expect(client).not_to have_received(:tv_details).with(1399)
  end

  it 'goes on with the next shows when TMDB fails' do
    create(:work, work_type: 'anime', tmdb_id: 209_867)
    allow(client).to receive(:tv_details).with(209_867).and_raise(ExternalApis::Tmdb::TmdbError, 'Not found')
    expect(imported_count).to eq(1)
  end

  it 'does not build a TMDB client without show to process' do
    show.destroy!
    imported_count
    expect(ExternalApis::Tmdb::Client).not_to have_received(:new)
  end
end
