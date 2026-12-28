# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbReleasesSyncJob do
  subject(:perform) { described_class.perform_now(pages: 2, date: Date.new(2026, 12, 21)) }

  let(:results) { { imported: 1, updated: 2, skipped: 0, errors: [], next_page: nil } }

  before { allow(WorkImporter).to receive(:call).and_return(results) }

  def movie_filters
    { media_type: :movies, pages: 2, min_movie_votes: nil,
      'primary_release_date.gte': '2026-11-21', 'primary_release_date.lte': '2027-06-19' }
  end

  def tv_filters
    { media_type: :tv, import_seasons: true, 'air_date.gte': '2026-11-21', 'air_date.lte': '2027-06-19' }
  end

  it 'imports the movies released in the window, without requiring votes' do
    perform
    expect(WorkImporter).to have_received(:call).with(hash_including(movie_filters))
  end

  it 'imports the movies released in theaters only' do
    perform
    expect(WorkImporter).to have_received(:call)
      .with(hash_including(with_release_type: described_class::THEATRICAL_RELEASE_TYPES))
  end

  it 'imports the TV shows with an episode aired in the window, with their seasons' do
    perform
    expect(WorkImporter).to have_received(:call).with(hash_including(tv_filters)).twice
  end

  it 'imports the new works only, the existing ones being refreshed elsewhere' do
    perform
    expect(WorkImporter).to have_received(:call).with(hash_including(update_existing: false)).exactly(3).times
  end

  it 'imports the animes separately' do
    perform
    expect(WorkImporter).to have_received(:call).with(hash_including(work_type: 'anime', with_genres: '16'))
  end

  it 'imports the animes from Japan only' do
    perform
    expect(WorkImporter).to have_received(:call).with(hash_including(work_type: 'anime', with_origin_country: 'JP'))
  end

  it 'returns the results by kind of work' do
    expect(perform.keys).to eq([:movies, :series, :anime])
  end

  context 'with import errors' do
    let(:results) { { imported: 0, updated: 0, skipped: 0, errors: [{ title: 'Dune', error: 'invalid' }] } }

    it 'fails so that the errors are reported' do
      expect { perform }.to raise_error(described_class::ImportError)
    end
  end
end
