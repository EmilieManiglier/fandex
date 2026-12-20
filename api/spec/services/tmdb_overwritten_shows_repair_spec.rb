# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbOverwrittenShowsRepair do
  subject(:repaired_shows) { repair.call }

  let(:repair) { described_class.new(dry_run: false) }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  # The show "El Chema" overwritten by the movie "Argo", sharing its TMDB id
  let!(:show) do
    create(:work, work_type: 'movie', title: 'Argo', source: 'tmdb', tmdb_id: 68_734, runtime: 120,
                  runtime_synced_at: Time.current)
  end
  let!(:season) do
    create(:work, work_type: 'serie', parent_work: show, season_number: 1, title: 'El Chema - Saison 1')
  end

  before do
    create(:work, work_type: 'movie', tmdb_id: 1)
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:tv_details).with(68_734).and_return(
      { 'id' => 68_734, 'name' => 'El Chema', 'original_name' => 'El Chema', 'first_air_date' => '2016-12-06',
        'genre_ids' => [], 'origin_country' => ['US'] }
    )
    allow(repair).to receive(:sleep)
  end

  it 'returns the movies with seasons, the overwritten shows' do
    expect(repaired_shows).to eq([show])
  end

  it 'gives back the TMDB title of the show' do
    repaired_shows
    expect(show.reload.title).to eq('El Chema')
  end

  it 'gives back the work type of its seasons' do
    repaired_shows
    expect(show.reload.work_type).to eq('serie')
  end

  it 'resets the runtime, so that the one of the show is synced' do
    repaired_shows
    expect(show.reload.runtime_synced_at).to be_nil
  end

  it 'keeps the season titles in line with the show' do
    season.update!(title: 'Argo - Saison 1')
    repaired_shows
    expect(season.reload.title).to eq('El Chema - Saison 1')
  end

  it 'leaves a show TMDB fails to return for a next run' do
    allow(client).to receive(:tv_details).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
    expect(repaired_shows).to be_empty
  end

  context 'with a dry run' do
    let(:repair) { described_class.new(dry_run: true) }

    it 'does not request TMDB' do
      repaired_shows
      expect(client).not_to have_received(:tv_details)
    end
  end
end
