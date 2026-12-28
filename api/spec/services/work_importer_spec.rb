# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkImporter do
  [
    [:movies, :discover_movies, :import_tmdb_movie],
    [:tv, :discover_tv, :import_tmdb_tv_show]
  ].each do |media_type, discovery_method, import_method|
    describe "#{media_type} popularity selection" do
      subject(:results) { importer.call }

      let(:client) { instance_double(ExternalApis::Tmdb::Client) }
      let(:importer) { described_class.new(source: :tmdb, media_type: media_type, **options) }
      let(:options) { { pages: :all, sort_by: 'release_date.asc', with_genres: '16' } }
      let(:popular_entry) { { 'id' => 1, 'popularity' => 75 } }
      let(:response) { { 'total_pages' => 500, 'results' => [popular_entry, { 'id' => 2, 'popularity' => 74.9 }] } }

      before do
        allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
        allow(client).to receive(discovery_method).and_return(response)
        allow(importer).to receive(:sleep)
        allow(importer).to receive(import_method)
      end

      it 'requests popular works separately for each origin country' do
        results
        expect_country_requests(discovery_method)
      end

      it 'imports the configured maximum number of pages for each country' do
        results
        expect(client).to have_received(discovery_method).exactly(4 * described_class::MAX_TMDB_PAGES).times
      end

      it 'does not schedule a continuation beyond the page limit' do
        expect(results[:next_page]).to be_nil
      end

      it 'imports popular works from every requested page' do
        results
        expect(importer).to have_received(import_method).with(popular_entry, any_args)
                                                        .exactly(4 * described_class::MAX_TMDB_PAGES).times
      end

      it 'excludes adult works from the discovery' do
        results
        expect(client).to have_received(discovery_method).with(hash_including(include_adult: false)).at_least(:once)
      end

      it 'excludes the works with a sexual content keyword from the discovery' do
        results
        expect(client).to have_received(discovery_method)
          .with(hash_including(without_keywords: ExternalApis::Tmdb::Client::SEXUAL_CONTENT_KEYWORD_IDS))
          .at_least(:once)
      end

      it 'imports works without imposing an absolute popularity threshold' do
        results
        expect(importer).to have_received(import_method).with(response['results'].last, any_args)
                                                        .exactly(4 * described_class::MAX_TMDB_PAGES).times
      end

      context 'when one country still has pages after the batch' do
        let(:options) { { pages: 1, with_origin_country: 'US|FR' } }

        before do
          allow(client).to receive(discovery_method).with(
            page: 1, with_origin_country: 'FR', **media_filters
          ).and_return(response.merge('total_pages' => 1))
        end

        it 'keeps the next page even if another country has finished' do
          expect(results[:next_page]).to eq(2)
        end
      end

      context 'when resuming an import' do
        let(:options) { { pages: :all, page_start: 2, with_origin_country: 'JP' } }

        before do
          allow(client).to receive(discovery_method).with(
            page: 2, with_origin_country: 'JP', **media_filters
          ).and_return(response.merge('results' => [popular_entry]))
        end

        it 'continues from the requested page' do
          results
          expect(client).to have_received(discovery_method).with(
            page: 3, with_origin_country: 'JP', **media_filters
          ).once
        end

        it 'continues to the page limit regardless of popularity scores' do
          results
          expect(client).to have_received(discovery_method).exactly(described_class::MAX_TMDB_PAGES - 1).times
        end
      end

      context 'when TMDB returns an empty page' do
        let(:response) { { 'total_pages' => 500, 'results' => [] } }

        it 'stops requesting pages for each country' do
          results
          expect(client).to have_received(discovery_method).exactly(4).times
        end

        it 'does not schedule a continuation' do
          expect(results[:next_page]).to be_nil
        end
      end

      define_method(:media_filters) do
        base = {
          sort_by: 'popularity.desc',
          include_adult: false,
          without_keywords: ExternalApis::Tmdb::Client::SEXUAL_CONTENT_KEYWORD_IDS
        }
        next base.merge(without_genres: described_class::EXCLUDED_TV_GENRE_IDS) if media_type == :tv

        base.merge('vote_count.gte': described_class::MIN_TMDB_MOVIE_VOTES)
      end

      def expect_country_requests(discovery_method)
        described_class::ALLOWED_ORIGIN_COUNTRIES.split('|').each do |country|
          filters = { page: 1, with_genres: '16', with_origin_country: country, **media_filters }
          expect(client).to have_received(discovery_method).with(**filters).once
        end
      end
    end
  end

  describe 'movie discovery filters' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) { described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'KR') }

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive(:discover_movies).and_return({ 'total_pages' => 1, 'results' => [] })
      allow(importer).to receive(:sleep)
    end

    it 'requires a minimum number of votes to keep unflagged adult films out' do
      importer.call
      expect(client).to have_received(:discover_movies)
        .with(hash_including('vote_count.gte': described_class::MIN_TMDB_MOVIE_VOTES))
    end

    context 'without minimum number of votes' do
      let(:importer) do
        described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'KR',
                            min_movie_votes: nil, with_release_type: '2|3')
      end

      it 'does not require votes' do
        importer.call
        expect(client).to have_received(:discover_movies).with(hash_excluding(:'vote_count.gte'))
      end

      it 'passes the release types' do
        importer.call
        expect(client).to have_received(:discover_movies).with(hash_including(with_release_type: '2|3'))
      end
    end

    context 'with a release window' do
      let(:importer) do
        described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'KR',
                            'primary_release_date.gte': '2026-11-21', 'primary_release_date.lte': '2027-06-19')
      end

      it 'requests the movies released in the window' do
        importer.call
        expect(client).to have_received(:discover_movies)
          .with(hash_including('primary_release_date.gte': '2026-11-21', 'primary_release_date.lte': '2027-06-19'))
      end
    end
  end

  describe 'TV show discovery filters' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) do
      described_class.new(source: :tmdb, media_type: :tv, pages: 1, with_origin_country: 'KR',
                          'air_date.gte': '2026-11-21', 'air_date.lte': '2027-06-19')
    end

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive(:discover_tv).and_return({ 'total_pages' => 1, 'results' => [] })
      allow(importer).to receive(:sleep)
    end

    it 'requests the shows with an episode aired in the window' do
      importer.call
      expect(client).to have_received(:discover_tv)
        .with(hash_including('air_date.gte': '2026-11-21', 'air_date.lte': '2027-06-19'))
    end
  end

  describe 'work created at the same time by another TMDB sync' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) { described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'US') }

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive(:discover_movies).and_return(
        { 'total_pages' => 1, 'results' => [{ 'id' => 4242, 'title' => 'Dune', 'original_title' => 'Dune' }] }
      )
      allow(importer).to receive(:sleep)
      allow(Work).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique)
    end

    it 'reports the conflict as an import error instead of stopping the sync' do
      expect(importer.call[:errors].pluck(:tmdb_id)).to eq([4242])
    end
  end

  describe 'works excluded by an admin' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:tmdb_entry) { { 'id' => 4242, 'title' => 'Dune', 'name' => 'Dune', 'original_title' => 'Dune' } }

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive_messages(
        discover_movies: { 'total_pages' => 1, 'results' => [tmdb_entry] },
        discover_tv: { 'total_pages' => 1, 'results' => [tmdb_entry] },
        movie_details: {}
      )
    end

    def import(media_type)
      importer = described_class.new(source: :tmdb, media_type: media_type, pages: 1, with_origin_country: 'US')
      allow(importer).to receive(:sleep)
      importer.call
    end

    it 'does not import an excluded movie again' do
      create(:excluded_work, source: 'tmdb_movie', external_id: 4242)
      expect { import(:movies) }.not_to change(Work, :count)
    end

    it 'does not import an excluded TV show again' do
      create(:excluded_work, source: 'tmdb_tv', external_id: 4242)
      expect { import(:tv) }.not_to change(Work, :count)
    end

    it 'imports the movie sharing its TMDB id with an excluded TV show' do
      create(:excluded_work, source: 'tmdb_tv', external_id: 4242)
      expect { import(:movies) }.to change(Work, :count).by(1)
    end
  end

  describe 'search columns of imported works' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) { described_class.new(source: :tmdb, media_type: :movies, pages: 1) }
    let(:tmdb_movie) do
      { 'id' => 4242, 'title' => 'Le Voyage de Chihiro', 'original_title' => 'Sen to Chihiro no Kamikakushi',
        'overview' => 'Une fillette égarée', 'release_date' => '2001-07-20', 'original_language' => 'ja' }
    end

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive(:discover_movies).and_return({ 'total_pages' => 1, 'results' => [tmdb_movie] })
      allow(client).to receive_messages(movie_details: { 'belongs_to_collection' => nil }, alternative_titles: {})
      allow(importer).to receive(:sleep)
    end

    it 'makes imported works searchable by title' do
      importer.call

      expect(Work.search('voyage de chihiro').pluck(:tmdb_id)).to eq([4242])
    end

    it 'makes imported works searchable by synopsis, accents ignored' do
      importer.call

      expect(Work.search('fillette egaree').pluck(:tmdb_id)).to eq([4242])
    end

    it 'does not match a term spanning two fields' do
      importer.call

      expect(Work.search('chihiro une fillette')).to be_empty
    end
  end

  describe 'franchise of imported movies' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) { described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'US') }
    let(:tmdb_movie) { { 'id' => 120, 'title' => 'La Communauté de l\'anneau', 'release_date' => '2001-12-19' } }
    let(:collection) { { 'id' => 119, 'name' => 'Le Seigneur des anneaux - Saga' } }

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive(:discover_movies).and_return({ 'total_pages' => 1, 'results' => [tmdb_movie] })
      allow(client).to receive(:movie_details).with(120).and_return({ 'belongs_to_collection' => collection })
      allow(importer).to receive(:sleep)
    end

    it 'links a new movie to the franchise of its TMDB collection' do
      importer.call
      expect(Work.find_by!(tmdb_id: 120).franchise.name).to eq('Le Seigneur des anneaux - Saga')
    end

    it 'does not request the details of an existing movie' do
      create(:work, tmdb_id: 120)
      importer.call
      expect(client).not_to have_received(:movie_details)
    end

    it 'imports a movie sharing the TMDB id of a TV show' do
      create(:work, work_type: 'serie', tmdb_id: 120)
      expect(importer.call[:imported]).to eq(1)
    end

    it 'leaves the TV show sharing the TMDB id of the movie unchanged' do
      show = create(:work, work_type: 'serie', title: 'Une série', tmdb_id: 120)
      described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'US',
                          update_existing: true).tap { |movie_importer| allow(movie_importer).to receive(:sleep) }.call
      expect(show.reload.title).to eq('Une série')
    end

    it 'imports the movie when TMDB fails to return its details' do
      allow(client).to receive(:movie_details).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
      expect(importer.call[:imported]).to eq(1)
    end
  end

  describe 'title of works without French translation' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:update_existing) { false }
    let(:importer) do
      described_class.new(source: :tmdb, media_type: :movies, pages: 1, with_origin_country: 'KR',
                          update_existing: update_existing)
    end
    let(:tmdb_movie) { { 'id' => 1_691_865, 'title' => korean_title, 'original_title' => korean_title } }

    def korean_title = '신병 더 무비: 군병원에 귀신이 산다'
    def english_title = 'New Recruit: Haunted Military Hospital'

    before do
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive_messages(discover_movies: { 'total_pages' => 1, 'results' => [tmdb_movie] },
                                        movie_details: { 'belongs_to_collection' => nil })
      allow(client).to receive(:english_title).with(:movie, 1_691_865).and_return(english_title)
      allow(importer).to receive(:sleep)
    end

    it 'imports the work under its English title' do
      importer.call
      expect(Work.find_by!(tmdb_id: 1_691_865).title).to eq(english_title)
    end

    it 'keeps the original title as alternative title' do
      importer.call
      expect(Work.find_by!(tmdb_id: 1_691_865).alternative_titles).to eq([korean_title])
    end

    it 'imports the work under its original title when TMDB fails to return the English one' do
      allow(client).to receive(:english_title).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
      importer.call
      expect(Work.find_by!(tmdb_id: 1_691_865).title).to eq(korean_title)
    end

    context 'with a readable French title' do
      let(:tmdb_movie) { { 'id' => 1_691_865, 'title' => 'Nouvelle recrue', 'original_title' => korean_title } }

      it 'does not request the English title' do
        importer.call
        expect(client).not_to have_received(:english_title)
      end
    end

    context 'with a work skipped since already imported' do
      before { create(:work, tmdb_id: 1_691_865, title: korean_title) }

      it 'does not request the English title' do
        importer.call
        expect(client).not_to have_received(:english_title)
      end
    end

    context 'when updating a work still under its original title' do
      let(:update_existing) { true }

      before { create(:work, tmdb_id: 1_691_865, title: korean_title, alternative_titles: []) }

      it 'updates the work to its English title' do
        importer.call
        expect(Work.find_by!(tmdb_id: 1_691_865).title).to eq(english_title)
      end

      it 'generates its slug again from its English title' do
        importer.call
        expect(Work.find_by!(tmdb_id: 1_691_865).slug).to eq('new-recruit-haunted-military-hospital')
      end
    end

    context 'when updating a work already under its English title' do
      let(:update_existing) { true }

      before { create(:work, tmdb_id: 1_691_865, title: english_title, alternative_titles: [korean_title]) }

      it 'does not request the English title again' do
        importer.call
        expect(client).not_to have_received(:english_title)
      end

      it 'keeps its English title' do
        importer.call
        expect(Work.find_by!(tmdb_id: 1_691_865).title).to eq(english_title)
      end
    end

    context 'when TMDB fails to return the English title of an existing work' do
      let(:update_existing) { true }

      before do
        create(:work, tmdb_id: 1_691_865, title: 'New Recruit', alternative_titles: ['신병'])
        allow(client).to receive(:english_title).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
      end

      it 'keeps the title of the work instead of its original one' do
        importer.call
        expect(Work.find_by!(tmdb_id: 1_691_865).title).to eq('New Recruit')
      end
    end
  end

  describe 'seasons imported together' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) { described_class.new(source: :tmdb, media_type: :tv, include_specials: true) }
    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie', tmdb_id: 42) }
    let(:tmdb_seasons) do
      [0, 1, 2].map { |number| { 'season_number' => number, 'episode_count' => 10 } }
    end

    def season(number)
      main_work.seasons.find_by!(season_number: number)
    end

    def progress_of(number)
      season(number).work_progresses.find_by(user: user)&.current_unit
    end

    before do
      allow(client).to receive(:tv_details).with(42, append_to_response: 'alternative_titles')
                                           .and_return({ 'seasons' => tmdb_seasons })
      allow(importer).to receive(:sleep)
      build(:work_rating, user: user, work: main_work, score: 8.0).save!(validate: false)
      create(:work_progress, user: user, work: main_work, current_unit: 15)
      importer.send(:import_seasons_for_work, main_work, client)
    end

    it 'moves the main work rating to the first season rather than to the specials' do
      expect(season(1).work_ratings.find_by(user: user).score).to eq(8.0)
    end

    it 'fills the first season with the main work progression' do
      expect(progress_of(1)).to eq(10)
    end

    it 'gives what is left of the progression to the next season' do
      expect(progress_of(2)).to eq(5)
    end

    it 'leaves the specials untracked' do
      expect(progress_of(0)).to be_nil
    end
  end

  describe 'TV show overwritten by the movie sharing its TMDB id' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) do
      described_class.new(source: :tmdb, media_type: :tv, pages: 1, with_origin_country: 'US', update_existing: true)
    end
    let!(:show) do
      create(:work, work_type: 'movie', title: 'Argo', tmdb_id: 68_734, runtime: 120, runtime_synced_at: Time.current)
    end

    before do
      create(:work, work_type: 'serie', parent_work: show, season_number: 1)
      tmdb_tv = { 'id' => 68_734, 'name' => 'El Chema', 'original_name' => 'El Chema', 'origin_country' => ['US'] }
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      allow(client).to receive(:discover_tv).and_return({ 'total_pages' => 1, 'results' => [tmdb_tv] })
      allow(importer).to receive(:sleep)
      importer.call
    end

    it 'gives the show its own data back' do
      expect(show.reload.title).to eq('El Chema')
    end

    it 'gives the show its work type back' do
      expect(show.reload.work_type).to eq('serie')
    end

    it 'resets the runtime of the movie' do
      expect(show.reload.runtime).to be_nil
    end

    it 'does not create a duplicate of the show' do
      expect(Work.where(tmdb_id: 68_734, parent_work_id: nil).count).to eq(1)
    end
  end

  describe 'alternative titles of an updated work' do
    let(:client) { instance_double(ExternalApis::Tmdb::Client) }
    let(:importer) do
      described_class.new(source: :tmdb, media_type: :tv, pages: 1, with_origin_country: 'JP', update_existing: true,
                          import_seasons: true)
    end
    let!(:show) do
      create(:work, work_type: 'anime', title: 'The Dawn of the Witch', tmdb_id: 124_363, original_language: 'ja',
                    alternative_titles: ['Added by an admin'])
    end

    before do
      tmdb_tv = { 'id' => 124_363, 'name' => 'The Dawn of the Witch', 'original_name' => '魔法使い黎明期',
                  'origin_country' => ['JP'], 'genre_ids' => [16], 'original_language' => 'ja' }
      romaji = { 'iso_3166_1' => 'JP', 'title' => 'Mahoutsukai Reimeiki', 'type' => 'Romaji' }
      allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
      tv_details = { 'seasons' => [], 'alternative_titles' => { 'results' => [romaji] } }
      discovery = { 'total_pages' => 1, 'results' => [tmdb_tv] }
      allow(client).to receive_messages(discover_tv: discovery, tv_details: tv_details)
      allow(importer).to receive(:sleep)
      importer.call
    end

    it 'keeps the titles added by an admin and adds the TMDB and romaji ones' do
      expect(show.reload.alternative_titles).to eq(['Added by an admin', '魔法使い黎明期', 'Mahoutsukai Reimeiki'])
    end
  end
end
