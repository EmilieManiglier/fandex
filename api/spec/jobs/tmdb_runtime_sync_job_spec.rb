# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbRuntimeSyncJob do
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let(:job) { described_class.new }
  let!(:movie) { create(:work, work_type: 'movie', tmdb_id: 10) }
  let!(:serie) { create(:work, work_type: 'serie', tmdb_id: 20) }
  let!(:season) { create(:work, work_type: 'serie', parent_work: serie, season_number: 2) }

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:movie_details).with(10).and_return({ 'runtime' => 112 })
    allow(client).to receive(:tv_details).with(20).and_return({ 'last_episode_to_air' => { 'runtime' => 44 } })
    episodes = [{ 'runtime' => 40 }, { 'runtime' => 50 }]
    allow(client).to receive(:tv_season_details).with(20, 2).and_return({ 'episodes' => episodes })
    allow(job).to receive(:sleep)
  end

  it 'fills the runtime of the movies' do
    job.perform
    expect(movie.reload.runtime).to eq(112)
  end

  it 'fills the average episode runtime of the series' do
    job.perform
    expect(serie.reload.runtime).to eq(44)
  end

  it 'fills the average episode runtime of the seasons' do
    job.perform
    expect(season.reload.runtime).to eq(45)
  end

  it 'returns the number of filled runtimes' do
    expect(job.perform).to eq(3)
  end

  it 'marks the works as synced' do
    job.perform
    expect(movie.reload.runtime_synced_at).to be_present
  end

  it 'does not request the synced works again' do
    movie.update!(runtime_synced_at: 1.day.ago)
    job.perform
    expect(client).not_to have_received(:movie_details)
  end

  it 'ignores the mangas' do
    create(:work, work_type: 'manga', tmdb_id: 30)
    expect(job.perform).to eq(3)
  end

  it 'ignores the works without TMDB id' do
    create(:work, work_type: 'movie')
    expect(job.perform).to eq(3)
  end

  it 'only requests the given number of works' do
    expect(job.perform(limit: 1)).to eq(1)
  end

  it 'does not build a TMDB client without work to process' do
    [movie, serie, season].each { |work| work.update!(runtime_synced_at: Time.current) }
    job.perform
    expect(ExternalApis::Tmdb::Client).not_to have_received(:new)
  end

  context 'when TMDB has no runtime' do
    before { allow(client).to receive(:movie_details).with(10).and_return({ 'runtime' => 0 }) }

    it 'marks a finished work as synced' do
      job.perform
      expect(movie.reload.runtime_synced_at).to be_present
    end

    it 'keeps an ongoing work pending' do
      movie.update!(status: 'ongoing')
      job.perform
      expect(movie.reload.runtime_synced_at).to be_nil
    end

    it 'keeps the runtime already known' do
      movie.update!(runtime: 98)
      job.perform
      expect(movie.reload.runtime).to eq(98)
    end
  end

  context 'when TMDB fails' do
    before { allow(client).to receive(:movie_details).with(10).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit') }

    it 'continues with the other works' do
      expect(job.perform).to eq(2)
    end

    it 'keeps the work pending' do
      job.perform
      expect(movie.reload.runtime_synced_at).to be_nil
    end
  end
end
