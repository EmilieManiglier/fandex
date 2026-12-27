# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbListedWorksRefresh do
  subject(:refresh) { described_class.call(date: today) }

  let(:today) { Date.new(2026, 12, 21) }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let(:list) { create(:list) }
  let(:upcoming_movie) do
    create(:work, work_type: 'movie', tmdb_id: 10, status: 'upcoming', release_date: Date.new(2027, 3, 1),
                  poster: 'https://example.com/old.jpg')
  end

  def movie_details
    { 'id' => 10, 'title' => 'Other title', 'release_date' => '2027-05-12', 'status' => 'Post Production',
      'vote_average' => 0, 'poster_path' => nil }
  end

  before do
    travel_to today.in_time_zone.change(hour: 8)
    create(:list_work, list: list, work: upcoming_movie)
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:movie_details).with(10).and_return(movie_details)
    allow_any_instance_of(described_class).to receive(:sleep) # rubocop:disable RSpec/AnyInstance
  end

  it 'updates the release date of a listed upcoming work' do
    refresh
    expect(upcoming_movie.reload.release_date).to eq(Date.new(2027, 5, 12))
  end

  it 'keeps the title of the work' do
    refresh
    expect(upcoming_movie.reload.title).not_to eq('Other title')
  end

  it 'keeps the images TMDB no longer knows' do
    refresh
    expect(upcoming_movie.reload.poster).to eq('https://example.com/old.jpg')
  end

  it 'stores when the work was refreshed' do
    freeze_time
    refresh
    expect(upcoming_movie.reload.tmdb_refreshed_at).to eq(Time.current)
  end

  it 'returns the number of refreshed works' do
    expect(refresh).to eq({ refreshed: 1, failed: 0 })
  end

  it 'refreshes a work with a release alert, even in no list' do
    alerted = create(:work, work_type: 'movie', tmdb_id: 14, status: 'upcoming', release_date: Date.new(2027, 3, 1))
    create(:release_alert, work: alerted)
    allow(client).to receive(:movie_details).with(14).and_return(movie_details.merge('id' => 14))
    refresh
    expect(client).to have_received(:movie_details).with(14)
  end

  it 'leaves out the works no list holds' do
    create(:work, work_type: 'movie', tmdb_id: 11, status: 'upcoming', release_date: Date.new(2027, 3, 1))
    refresh
    expect(client).to have_received(:movie_details).once
  end

  it 'leaves out the works released long ago' do
    create(:list_work, list: list, work: create(:work, tmdb_id: 12, status: 'finished', release_date: '2010-01-01'))
    refresh
    expect(client).to have_received(:movie_details).once
  end

  it 'refreshes the finished works released recently' do
    recent = create(:work, tmdb_id: 13, status: 'finished', release_date: today - 10)
    create(:list_work, list: list, work: recent)
    allow(client).to receive(:movie_details).with(13).and_return(movie_details.merge('id' => 13))
    refresh
    expect(client).to have_received(:movie_details).with(13)
  end

  context 'when a TMDB sync running alongside creates the same record' do
    before { allow(TmdbSeasonsImporter).to receive(:call).and_raise(ActiveRecord::RecordNotUnique) }

    it 'counts it as failed and goes on' do
      upcoming_movie.update!(work_type: 'serie')
      allow(client).to receive(:tv_details).with(10).and_return({ 'id' => 10, 'first_air_date' => '2027-03-01' })
      expect(refresh).to eq({ refreshed: 0, failed: 1 })
    end
  end

  context 'when TMDB fails to return a work' do
    before do
      allow(client).to receive(:movie_details).with(10).and_raise(ExternalApis::Tmdb::TmdbError, 'Not found')
    end

    it 'counts it as failed' do
      expect(refresh).to eq({ refreshed: 0, failed: 1 })
    end
  end

  context 'with an ongoing series' do
    let(:series) { create(:work, work_type: 'serie', tmdb_id: 20, status: 'ongoing', release_date: '2022-06-23') }

    before do
      upcoming_movie.update!(status: 'finished', release_date: '2010-01-01')
      seasons = [{ 'season_number' => 1, 'air_date' => '2022-06-23' },
                 { 'season_number' => 2, 'air_date' => '2027-06-25' }]
      allow(client).to receive(:tv_details).with(20).and_return(
        { 'id' => 20, 'name' => 'The Bear', 'first_air_date' => '2022-06-23', 'status' => 'Returning Series',
          'seasons' => seasons }
      )
    end

    it 'is refreshed weekly only when its release is not close' do
      series.update!(tmdb_refreshed_at: 2.days.ago)
      create(:list_work, list: list, work: series)
      refresh
      expect(client).not_to have_received(:tv_details)
    end

    it 'is refreshed again after a week' do
      series.update!(tmdb_refreshed_at: 8.days.ago)
      create(:list_work, list: list, work: series)
      refresh
      expect(client).to have_received(:tv_details).with(20)
    end

    it 'imports its new seasons' do
      create(:list_work, list: list, work: series)
      refresh
      expect(series.seasons.find_by(season_number: 2).release_date).to eq(Date.new(2027, 6, 25))
    end

    it 'is refreshed when one of its seasons only is listed' do
      season = create(:work, work_type: 'serie', parent_work: series, season_number: 1)
      create(:work, work_type: 'serie', parent_work: series, season_number: 2)
      create(:list_work, list: list, work: season)
      refresh
      expect(client).to have_received(:tv_details).with(20)
    end
  end
end
