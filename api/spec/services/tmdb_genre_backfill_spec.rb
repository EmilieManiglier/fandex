# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbGenreBackfill do
  subject(:results) { backfill.call }

  let(:backfill) { described_class.new }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:movie) { create(:work, title: 'Parasite', work_type: 'movie', source: 'tmdb', tmdb_id: 496_243) }
  let!(:anilist_drama) { Genre.create!(name: 'Drame') }

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:genres).with(:movie).and_return([{ 'id' => 18, 'name' => 'Drame' },
                                                               { 'id' => 53, 'name' => 'Thriller' }])
    allow(client).to receive(:genres).with(:tv).and_return([{ 'id' => 18, 'name' => 'Drame' }])
    allow(client).to receive(:movie_details).with(496_243).and_return('genres' => [{ 'id' => 18 }, { 'id' => 53 }])
    allow(backfill).to receive(:sleep)
  end

  it 'counts the created or linked genres and the works given their genres' do
    expect(results).to eq(genres: 2, works: 1)
  end

  it 'creates the missing TMDB genres' do
    results
    expect(Genre.find_by(tmdb_id: 53)&.name).to eq('Thriller')
  end

  it 'links the genre created by name to its TMDB namesake' do
    results
    expect(anilist_drama.reload.tmdb_id).to eq(18)
  end

  it 'does not duplicate the genre created by name' do
    results
    expect(Genre.where(slug: 'drame').count).to eq(1)
  end

  it 'gives their genres to the TMDB works without any' do
    results
    expect(movie.reload.genres.map(&:tmdb_id)).to contain_exactly(18, 53)
  end

  it 'does not request the works already having genres' do
    show = create(:work, title: 'Arcane', work_type: 'serie', source: 'tmdb', tmdb_id: 94_605)
    show.genres = [anilist_drama]
    allow(client).to receive(:tv_details)
    results
    expect(client).not_to have_received(:tv_details)
  end

  it 'keeps the work without genres when TMDB fails to return them' do
    allow(client).to receive(:movie_details).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
    results
    expect(movie.reload.genres).to be_empty
  end
end
