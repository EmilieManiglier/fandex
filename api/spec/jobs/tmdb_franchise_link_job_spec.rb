# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbFranchiseLinkJob do
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:movie) { create(:work, work_type: 'movie', tmdb_id: 120) }
  let!(:other_movie) { create(:work, work_type: 'movie', tmdb_id: 121) }
  let(:job) { described_class.new }
  let(:collection) { { 'id' => 119, 'name' => 'Saga' } }

  before do
    create(:work, work_type: 'movie', tmdb_id: 122, franchise: create(:franchise))
    create(:work, work_type: 'serie', tmdb_id: 123)
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:movie_details).and_return({ 'belongs_to_collection' => nil })
    allow(client).to receive(:movie_details).with(120).and_return({ 'belongs_to_collection' => collection })
    allow(job).to receive(:sleep)
  end

  it 'requests the TMDB movies without franchise only' do
    job.perform
    expect(client).to have_received(:movie_details).twice
  end

  it 'returns the number of linked movies' do
    expect(job.perform).to eq(1)
  end

  it 'links the movies to the franchise of their collection' do
    job.perform
    expect(movie.reload.franchise.name).to eq('Saga')
  end

  it 'only processes the given works' do
    job.perform(work_ids: [other_movie.id])
    expect(client).to have_received(:movie_details).once
  end

  it 'does not build a TMDB client without movie to process' do
    job.perform(work_ids: [])
    expect(ExternalApis::Tmdb::Client).not_to have_received(:new)
  end

  it 'continues when TMDB fails for a movie' do
    allow(client).to receive(:movie_details).with(121).and_raise(ExternalApis::Tmdb::TmdbError, 'Resource not found')
    expect(job.perform).to eq(1)
  end
end
