# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbSeasonsImportJob do
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:show) { create(:work, title: 'Dark', work_type: 'serie', source: 'tmdb', tmdb_id: 70_523) }
  let(:tv_details) do
    { 'seasons' => [
      { 'season_number' => 0, 'episode_count' => 2 },
      { 'season_number' => 1, 'episode_count' => 10 },
      { 'season_number' => 2, 'episode_count' => 8 }
    ] }
  end

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:tv_details).with(70_523).and_return(tv_details)
  end

  it 'imports the regular seasons of the show' do
    described_class.perform_now(work_id: show.id)
    expect(show.seasons.order(:season_number).pluck(:season_number, :episode_count)).to eq([[1, 10], [2, 8]])
  end

  it 'names the seasons after the show' do
    described_class.perform_now(work_id: show.id)
    expect(show.seasons.find_by!(season_number: 1).title).to eq('Dark - Saison 1')
  end

  it 'does not request TMDB for a movie' do
    movie = create(:work, work_type: 'movie', tmdb_id: 438_631)
    described_class.perform_now(work_id: movie.id)
    expect(client).not_to have_received(:tv_details)
  end

  it 'does not request TMDB for a show without TMDB id' do
    manual_show = create(:work, work_type: 'serie', tmdb_id: nil)
    described_class.perform_now(work_id: manual_show.id)
    expect(client).not_to have_received(:tv_details)
  end

  it 'does nothing when the work no longer exists' do
    described_class.perform_now(work_id: 0)
    expect(client).not_to have_received(:tv_details)
  end

  it 'does not request TMDB for a season' do
    season = create(:work, work_type: 'serie', tmdb_id: 1, parent_work: show, season_number: 1)
    described_class.perform_now(work_id: season.id)
    expect(client).not_to have_received(:tv_details)
  end

  it 'retries later when TMDB fails' do
    allow(client).to receive(:tv_details).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
    described_class.perform_now(work_id: show.id)
    expect(described_class).to have_been_enqueued.with(work_id: show.id)
  end

  it 'does not fail when the TMDB sync created the same season meanwhile' do
    allow(TmdbSeasonsImporter).to receive(:call).and_raise(ActiveRecord::RecordNotUnique)
    expect { described_class.perform_now(work_id: show.id) }.not_to raise_error
  end
end
