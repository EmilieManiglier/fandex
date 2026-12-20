# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbSexualContentPurge do
  subject(:purged_works) { purge.call }

  let(:purge) { described_class.new(dry_run: false) }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:flagged_movie) { create(:work, work_type: 'movie', source: 'tmdb', tmdb_id: 1) }
  let!(:flagged_show) { create(:work, work_type: 'anime', source: 'tmdb', tmdb_id: 2) }
  # TMDB ids of movies and TV shows are distinct: this one is the id of a flagged movie
  let!(:show_with_a_flagged_movie_id) { create(:work, work_type: 'serie', source: 'tmdb', tmdb_id: 3) }

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:discover_movies) do |page:, **|
      { 'total_pages' => 2, 'results' => page == 1 ? [{ 'id' => 1 }] : [{ 'id' => 3 }] }
    end
    allow(client).to receive(:discover_tv).and_return({ 'total_pages' => 1, 'results' => [{ 'id' => 2 }] })
    allow(purge).to receive(:sleep)
    create(:work, work_type: 'movie', source: 'tmdb', tmdb_id: 4)
  end

  it 'returns the works having a sexual content keyword' do
    expect(purged_works).to contain_exactly(flagged_movie, flagged_show)
  end

  it 'deletes them' do
    purged_works
    expect(Work.where(id: [flagged_movie.id, flagged_show.id])).to be_empty
  end

  it 'deletes the works of the hentai genre, whatever their source' do
    manga = create(:work, work_type: 'manga', source: 'anilist')
    manga.genres << Genre.create!(name: 'Hentai', slug: 'hentai')

    expect(purged_works).to include(manga)
  end

  it 'keeps a TV show whose id is the one of a flagged movie' do
    purged_works
    expect(Work.exists?(show_with_a_flagged_movie_id.id)).to be(true)
  end

  it 'searches the works having any of the keywords, adult ones included' do
    purged_works
    expect(client).to have_received(:discover_tv).with(
      page: 1, with_keywords: ExternalApis::Tmdb::Client::SEXUAL_CONTENT_KEYWORD_IDS, include_adult: true
    )
  end

  it 'reads every page of the results' do
    purged_works
    expect(client).to have_received(:discover_movies).twice
  end

  context 'with a dry run' do
    let(:purge) { described_class.new(dry_run: true) }

    it 'deletes nothing' do
      expect { purged_works }.not_to change(Work, :count)
    end
  end
end
