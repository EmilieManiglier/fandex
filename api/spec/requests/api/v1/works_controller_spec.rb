# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorksController do
  describe '#GET /api/v1/works/suggestions' do
    let(:path) { '/api/v1/works/suggestions' }

    before do
      create(:work, title: 'Another Batman Story', release_date: '2010-01-01')
      create(:work, title: 'Batman', release_date: '1989-01-01')
      create(:work, title: 'Gotham', alternative_titles: ['Batman Begins'], release_date: '2014-01-01')
      create(:work, title: 'Unrelated', synopsis: 'Nothing to see')
    end

    context 'with a matching term' do
      before { get path, params: { search: 'bâtman' } }

      it 'returns matching works ranked by relevance' do
        expect(json_response['works'].pluck('title')).to eq(['Batman', 'Another Batman Story', 'Gotham'])
      end

      it 'returns the total count of matching works' do
        expect(json_response['meta']['count']).to eq(3)
      end

      it 'returns a lightweight payload' do
        expect(json_response['works'].first.keys).to contain_exactly(
          'alternative_titles', 'id', 'poster', 'release_date', 'release_year', 'slug', 'title', 'work_type',
          'to_watch', 'watched', 'matched_person'
        )
      end

      it 'returns no matched person for a match on the title' do
        expect(json_response['works'].pluck('matched_person')).to all(be_nil)
      end
    end

    context 'with the name of a cast member' do
      before do
        create(:work, title: 'Matrix', cast_members: [{ 'id' => 6384, 'name' => 'Keanu Reeves' }])
        get path, params: { search: 'keanu reeves' }
      end

      it 'returns the works the person played in' do
        expect(json_response['works'].pluck('title')).to eq(['Matrix'])
      end

      it 'returns the matched person' do
        expect(json_response['works'].first['matched_person']).to eq('name' => 'Keanu Reeves', 'role' => 'cast')
      end
    end

    context 'when the current user has a work in their "Vu" list' do
      include_context 'with authenticated user'

      before do
        user.lists.find_by!(slug: List::WATCHED_SLUG).list_works.create!(work: Work.find_by!(title: 'Batman'))
        get path, params: { search: 'batman' }
      end

      it 'returns the status of each work' do
        expect(json_response['works'].to_h { |work| [work['title'], work.values_at('watched', 'to_watch')] })
          .to include('Batman' => [true, false], 'Another Batman Story' => [false, false])
      end
    end

    context 'when signed out' do
      before { get path, params: { search: 'batman' } }

      it 'returns null statuses' do
        expect(json_response['works'].flat_map { |work| work.values_at('watched', 'to_watch') }.uniq).to eq([nil])
      end
    end

    context 'with a limit' do
      before { get path, params: { search: 'batman', limit: 1 } }

      it 'limits the returned works' do
        expect(json_response['works'].pluck('title')).to eq(['Batman'])
      end

      it 'still counts every matching work' do
        expect(json_response['meta']['count']).to eq(3)
      end
    end

    it 'caps the limit' do
      stub_const("#{described_class}::SUGGESTIONS_MAX_LIMIT", 2)
      get path, params: { search: 'batman', limit: 100 }

      expect(json_response['works'].size).to eq(described_class::SUGGESTIONS_MAX_LIMIT)
    end

    it 'returns no work when the term is too short' do
      get path, params: { search: ' b ' }

      expect(json_response).to eq({ 'works' => [], 'meta' => { 'count' => 0 } })
    end

    it 'does not accept a format suffix' do
      get '/api/v1/works/suggestions.json', params: { search: 'batman' }

      expect(response).to have_http_status(:not_found)
    end

    it 'answers HEAD requests without a body' do
      head path, params: { search: 'batman' }

      expect(response.body).to be_empty
    end

    it 'filters by work type' do
      create(:work, title: 'Batman: The Animated Series', work_type: 'anime')
      get path, params: { search: 'batman', work_type: 'anime' }

      expect(json_response['works'].pluck('title')).to eq(['Batman: The Animated Series'])
    end

    context 'when the current user hides content' do
      let(:user) { create(:user, hidden_content: { anime: ['other'] }) }

      before do
        create(:work, title: 'Batman: The Animated Series', work_type: 'anime')
        sign_in(user)
        get path, params: { search: 'batman' }
      end

      it 'does not suggest the hidden works' do
        expect(json_response['works'].pluck('title')).not_to include('Batman: The Animated Series')
      end
    end

    it 'ignores an unknown work type' do
      get path, params: { search: 'batman', work_type: 'unknown' }

      expect(json_response['meta']['count']).to eq(3)
    end

    it 'excludes seasons' do
      parent = Work.find_by(title: 'Batman')
      create(:work, title: 'Batman Season 2', parent_work: parent, season_number: 2)
      get path, params: { search: 'batman season' }

      expect(json_response['works']).to be_empty
    end
  end

  describe '#GET /api/v1/works/facets' do
    let(:path) { '/api/v1/works/facets' }
    let(:drama) { Genre.create!(name: 'Drama', slug: 'drama') }
    let(:comedy) { Genre.create!(name: 'Comedy', slug: 'comedy') }

    before do
      create(:work, work_type: 'movie', status: 'finished', genres: [drama], global_rating: 8.5)
      create(:work, work_type: 'movie', status: 'ongoing', genres: [comedy], global_rating: 6.5)
      create(:work, work_type: 'serie', status: 'finished', genres: [drama, comedy], global_rating: 7.2)
    end

    context 'without filters' do
      before { get path }

      it_behaves_like 'successful status'

      it 'returns the total count of works' do
        expect(json_response['total']).to eq(3)
      end

      it 'counts works by type' do
        expect(json_response['work_types']).to eq({ 'movie' => 2, 'serie' => 1 })
      end

      it 'counts works by genre' do
        expect(json_response['genres']).to eq({ 'drama' => 2, 'comedy' => 2 })
      end

      it 'counts works above each rating threshold' do
        expect(json_response['min_rating']).to eq(
          { '1' => 3, '2' => 3, '3' => 3, '4' => 3, '5' => 3, '6' => 3, '7' => 2, '8' => 1, '9' => 0, '10' => 0 }
        )
      end

      it 'does not suggest a blocking filter' do
        expect(json_response['blocking_filter']).to be_nil
      end
    end

    context 'when the current user hides content' do
      before do
        sign_in(create(:user, hidden_content: { serie: ['other'] }))
        get path
      end

      it 'does not count the hidden works' do
        expect(json_response['work_types']).to eq({ 'movie' => 2 })
      end
    end

    context 'with filters' do
      before { get path, params: { work_type: 'movie', genres: ['drama'] } }

      it 'counts the works matching every filter' do
        expect(json_response['total']).to eq(1)
      end

      it 'counts the types while ignoring the type filter' do
        expect(json_response['work_types']).to eq({ 'movie' => 1, 'serie' => 1 })
      end

      it 'counts the genres while ignoring the genres filter' do
        expect(json_response['genres']).to eq({ 'drama' => 1, 'comedy' => 1 })
      end

      it 'counts the statuses with every filter' do
        expect(json_response['status']).to eq({ 'finished' => 1 })
      end
    end

    context 'with a list of the current user' do
      before do
        user = create(:user)
        list = create(:list, user: user)
        create(:list_work, list: list, work: Work.find_by!(work_type: 'serie'))
        sign_in(user)
        get path, params: { list: list.slug }
      end

      it 'counts the works of the list only' do
        expect(json_response['work_types']).to eq({ 'serie' => 1 })
      end
    end

    context 'when no work matches' do
      before { get path, params: { genres: ['comedy'], min_rating: 8 } }

      it 'suggests removing the filter that brings back the most works' do
        expect(json_response['blocking_filter']).to eq({ 'filter' => 'min_rating', 'count' => 2 })
      end
    end

    context 'when no filter can bring works back' do
      before { get path, params: { search: 'nothing matches', work_type: 'manhwa' } }

      it 'does not suggest a blocking filter' do
        expect(json_response['blocking_filter']).to be_nil
      end
    end

    context 'when signed out and the counts were cached' do
      include_context 'with public cache'

      before do
        get path
        Work.update_all(work_type: 'anime') # rubocop:disable Rails/SkipsModelValidations
        get path
      end

      it 'returns the cached counts until a work is saved' do
        expect(json_response['work_types']).to eq({ 'movie' => 2, 'serie' => 1 })
      end
    end
  end

  describe '#GET /api/v1/works/keywords' do
    let(:path) { '/api/v1/works/keywords' }

    before do
      create(:work, work_type: 'movie', keywords: ['music', 'band'])
      create(:work, work_type: 'movie', keywords: ['musical', 'band'])
      create(:work, work_type: 'anime', keywords: ['Music', 'School'])
    end

    context 'without term' do
      before { get path }

      it_behaves_like 'successful status'

      it 'returns the keywords, the most used first, whatever their case' do
        expect(json_response.pluck('value')).to eq(['band', 'music', 'musical', 'school'])
      end
    end

    context 'with a term' do
      before { get path, params: { term: 'MUS' } }

      it 'returns the keywords containing the term with their counts' do
        expect(json_response.pluck('value', 'count')).to eq([['music', 2], ['musical', 1]])
      end
    end

    context 'with a term matching the label of a capitalized keyword' do
      before { get path, params: { term: 'school' } }

      it 'returns the label with a leading capital' do
        expect(json_response.first['label']).to eq('School')
      end
    end

    context 'with selected keywords not matching the term' do
      before { get path, params: { term: 'mus', keywords: ['school'] } }

      it 'returns the selected keywords first' do
        expect(json_response.pluck('value')).to eq(['school', 'music', 'musical'])
      end
    end

    context 'with other filters' do
      before { get path, params: { work_type: 'anime' } }

      it 'counts the works matching the other filters only' do
        expect(json_response.pluck('value', 'count')).to eq([['music', 1], ['school', 1]])
      end
    end

    context 'when the term holds a LIKE wildcard' do
      before { get path, params: { term: '%' } }

      it 'matches the wildcard literally' do
        expect(json_response).to eq([])
      end
    end

    context 'when signed out and the keywords were cached' do
      include_context 'with public cache'

      before do
        get path, params: { term: 'school' }
        Work.update_all(keywords: []) # rubocop:disable Rails/SkipsModelValidations
        get path, params: { term: 'school' }
      end

      it 'returns the cached keywords until a work is saved' do
        expect(json_response.pluck('value')).to eq(['school'])
      end
    end
  end

  describe '#GET /api/v1/works/languages' do
    before do
      create(:work, original_language: 'ja')
      parent = create(:work, original_language: 'en')
      create(:work, original_language: 'ja')
      create(:work, original_language: nil)
      create(:work, original_language: 'de', parent_work: parent, season_number: 1)
      get '/api/v1/works/languages'
    end

    it_behaves_like 'successful status'

    it 'returns each original language of the main works once, sorted' do
      expect(json_response).to eq(['en', 'ja'])
    end

    context 'when signed out and the languages were cached' do
      include_context 'with public cache'

      before do
        get '/api/v1/works/languages'
        Work.update_all(original_language: 'fr') # rubocop:disable Rails/SkipsModelValidations
        get '/api/v1/works/languages'
      end

      it 'returns the cached languages until a work is saved' do
        expect(json_response).to eq(['en', 'ja'])
      end
    end
  end

  describe '#GET /api/v1/works/stats' do
    before do
      create_list(:work, 2, work_type: 'movie')
      create(:work, work_type: 'serie')
      create(:work, work_type: 'anime')

      get '/api/v1/works/stats'
    end

    it_behaves_like 'successful status'
    it_behaves_like 'json content type'

    it 'returns the total works count' do
      expect(json_response['total']).to eq(4)
    end

    it 'returns counts for every work type' do
      expect(json_response['by_type']).to eq(
        {
          'movie' => 2,
          'serie' => 1,
          'anime' => 1,
          'manga' => 0,
          'manhwa' => 0
        }
      )
    end
  end

  describe '#GET /api/v1/works' do
    before do
      create_list(:work, 10, global_rating: 4.0)
      get '/api/v1/works', params: { page: 1, limit: 5 }
    end

    it_behaves_like 'successful status'
    it_behaves_like 'json content type'

    it 'returns works ordered by release date' do
      expect(json_response['works'].first['release_date']).to be >= json_response['works'].last['release_date']
    end

    it 'renders empty fields as null instead of an empty string' do
      expect(json_response['works'].first['parent_work_id']).to be_nil
    end

    it 'orders dated works before undated works regardless of source' do
      newest_tmdb = create(:work, source: :tmdb, release_date: '2026-01-01')
      manual = create(:work, source: :manual, release_date: '2025-01-01')
      oldest_tmdb = create(:work, source: :tmdb, release_date: '2023-01-01')
      undated_manual = create(:work, source: :manual, release_date: nil)
      undated_tmdb = create(:work, source: :tmdb, release_date: nil)
      expected_slugs = [newest_tmdb, manual, oldest_tmdb, undated_manual, undated_tmdb].map(&:slug)

      get '/api/v1/works', params: { limit: 100 }

      slugs = json_response['works'].pluck('slug') & expected_slugs
      expect(slugs.first(3)).to eq([newest_tmdb.slug, manual.slug, oldest_tmdb.slug])
      expect(slugs.last(2)).to contain_exactly(undated_manual.slug, undated_tmdb.slug)
    end

    it 'does not return season works in the catalogue' do
      parent_work = create(:work, title: 'One Piece', global_rating: 4.0)
      season_work = create(:work, parent_work: parent_work, season_number: 1, title: 'One Piece - Saison 1',
                                  global_rating: 4.0)

      get '/api/v1/works', params: { page: 1, limit: 100 }

      slugs = json_response['works'].pluck('slug')
      expect(slugs).to include(parent_work.slug)
      expect(slugs).not_to include(season_work.slug)
    end

    it 'caps the number of works per page' do
      get '/api/v1/works', params: { limit: 10_000 }

      expect(json_response['meta']['limit']).to eq(described_class::INDEX_MAX_LIMIT)
    end

    context 'with pagination' do
      let(:expected_meta) do
        {
          limit: 5,
          next: 2,
          page: 1,
          count: 10
        }
      end

      it 'returns paginated works' do
        expect(json_response['works'].size).to eq(5)
      end

      it 'returns pagination meta' do
        expect(json_response['meta']).to eq(expected_meta.stringify_keys)
      end
    end

    describe 'filters' do
      describe 'work_type' do
        let!(:movie) { create(:work, work_type: 'movie', global_rating: 4.0) }
        let!(:serie) { create(:work, work_type: 'serie', global_rating: 4.0) }
        let!(:anime) { create(:work, work_type: 'anime', global_rating: 4.0) }
        let!(:manga) { create(:work, work_type: 'manga', global_rating: 4.0) }

        before { get '/api/v1/works', params: { work_type: work_type } }

        context 'when filtering by movie' do
          let(:work_type) { 'movie' }

          it 'returns movies' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(movie.slug)
          end

          it 'does not return other types' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(serie.slug, anime.slug, manga.slug)
          end
        end

        context 'when filtering by serie' do
          let(:work_type) { 'serie' }

          it 'returns only series' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(serie.slug)
          end

          it 'does not return other types' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(movie.slug, anime.slug, manga.slug)
          end
        end

        context 'when filtering by anime' do
          let(:work_type) { 'anime' }

          it 'returns animes' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(anime.slug)
          end

          it 'does not return other types' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(movie.slug, serie.slug, manga.slug)
          end
        end

        context 'when filtering by several types' do
          let(:work_type) { ['movie', 'anime'] }

          it 'returns the works of every selected type' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(movie.slug, anime.slug)
          end

          it 'does not return the other types' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(serie.slug, manga.slug)
          end
        end
      end

      describe 'with_poster' do
        let!(:work_with_poster_image) { create(:work, poster: nil, global_rating: 4.0) }
        let!(:work_with_poster_url) { create(:work, global_rating: 4.0) }
        let!(:work_without_poster) { create(:work, poster: nil, global_rating: 4.0) }
        let!(:work_with_empty_poster) { create(:work, poster: '', global_rating: 4.0) }

        before do
          work_with_poster_image.poster_image.attach(
            io: StringIO.new('poster'), filename: 'poster.jpg', content_type: 'image/jpeg'
          )
          get '/api/v1/works', params: { with_poster: true }
        end

        it 'returns works with an uploaded poster image' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(work_with_poster_image.slug)
        end

        it 'returns works with a poster URL' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(work_with_poster_url.slug)
        end

        it 'does not return works without a poster' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).not_to include(work_without_poster.slug, work_with_empty_poster.slug)
        end
      end

      describe 'with_release_date' do
        let!(:work_with_date) { create(:work, release_date: '2024-01-01', global_rating: 4.0) }
        let!(:work_without_date) { create(:work, release_date: nil, global_rating: 4.0) }

        before { get '/api/v1/works', params: { with_release_date: true } }

        it 'returns only works with a release date' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(work_with_date.slug)
        end

        it 'does not return works without a release date' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).not_to include(work_without_date.slug)
        end
      end

      describe 'with_top_rating' do
        let!(:work_with_rating) { create(:work, global_rating: 4.5) }
        let!(:work_without_rating) { create(:work, global_rating: nil) }

        before do
          create(:work, global_rating: 2.0)
          get '/api/v1/works', params: { with_top_rating: true }
        end

        it 'returns only works with a global rating' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(work_with_rating.slug)
        end

        it 'does not return works without a global rating' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).not_to include(work_without_rating.slug)
        end

        it 'orders works by global_rating desc' do
          ratings = json_response['works'].pluck('global_rating').compact
          expect(ratings).to eq(ratings.sort.reverse)
        end
      end

      describe 'next season to follow' do
        let(:user) { create(:user) }
        let!(:main_work) { create(:work, work_type: 'serie') }
        let(:returned_work) { json_response['works'].find { |work| work['slug'] == main_work.slug } }

        before do
          first_season = create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 5)
          create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, episode_count: 5)
          create(:work_progress, user: user, work: first_season, current_unit: 5)
          sign_in(user)
          get '/api/v1/works', params: { limit: 100 }
        end

        it 'gives the next season of the works the user started' do
          expect(returned_work['next_season']).to include('season_number' => 2, 'status' => 'to_watch')
        end
      end

      describe 'watched' do
        let(:user) { create(:user) }
        let!(:watched_work) { create(:work) }
        let!(:unwatched_work) { create(:work) }
        let(:returned_works) { json_response['works'].to_h { |work| [work['slug'], work['watched']] } }

        before { user.lists.find_by!(slug: List::WATCHED_SLUG).list_works.create!(work: watched_work) }

        context 'when authenticated' do
          before do
            sign_in(user)
            get '/api/v1/works', params: { limit: 100 }
          end

          it 'marks the work of the "Vu" list as watched' do
            expect(returned_works[watched_work.slug]).to be(true)
          end

          it 'marks the other works as not watched' do
            expect(returned_works[unwatched_work.slug]).to be(false)
          end
        end

        context 'when not authenticated' do
          before { get '/api/v1/works', params: { limit: 100 } }

          it 'returns null' do
            expect(returned_works.values.uniq).to eq([nil])
          end
        end
      end

      describe 'to_watch' do
        let(:user) { create(:user) }
        let!(:to_watch_work) { create(:work) }
        let!(:other_work) { create(:work) }
        let(:returned_works) { json_response['works'].to_h { |work| [work['slug'], work['to_watch']] } }

        before do
          user.lists.find_by!(slug: List::TO_WATCH_SLUG).list_works.create!(work: to_watch_work)
          sign_in(user)
          get '/api/v1/works', params: { limit: 100 }
        end

        it 'marks the work of the "À voir" list as to watch' do
          expect(returned_works[to_watch_work.slug]).to be(true)
        end

        it 'marks the other works as not to watch' do
          expect(returned_works[other_work.slug]).to be(false)
        end
      end

      describe 'user_rating' do
        let(:user) { create(:user) }
        let!(:high_rating_work) { create(:work) }
        let!(:low_rating_work) { create(:work) }
        let!(:unrated_work) { create(:work) }

        before do
          user.work_ratings.create!(work: high_rating_work, score: 9.0)
          user.work_ratings.create!(work: low_rating_work, score: 3.0)
          create(:work_rating, work: unrated_work, score: 10.0)
        end

        context 'when authenticated' do
          before do
            sign_in(user)
            get '/api/v1/works', params: { user_rating: 'desc', limit: 100 }
          end

          it 'returns only works rated by the current user, ordered by their score' do
            expect(json_response['works'].pluck('slug')).to eq([high_rating_work.slug, low_rating_work.slug])
          end
        end

        context 'when a main work is rated season by season' do
          let!(:main_work) { create(:work, work_type: 'serie') }

          before do
            [4.0, 8.0].each_with_index do |score, index|
              season = create(:work, work_type: 'serie', parent_work: main_work, season_number: index + 1)
              user.work_ratings.create!(work: season, score: score)
            end
            sign_in(user)
            get '/api/v1/works', params: { user_rating: 'desc', limit: 100 }
          end

          it 'orders it by the average of the user season ratings' do
            expect(json_response['works'].pluck('slug')).to eq([high_rating_work.slug, main_work.slug,
                                                                low_rating_work.slug])
          end
        end

        context 'when a list holds a season' do
          let(:season) do
            main_work = create(:work, work_type: 'serie')
            create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)
            create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
          end

          before do
            list = create(:list, user: user)
            user.work_ratings.create!(work: season, score: 5.0)
            [high_rating_work, season, low_rating_work].each { |work| list.works << work }
            sign_in(user)
            get '/api/v1/works', params: { list: list.slug, user_rating: 'desc', limit: 100 }
          end

          it 'orders the season by its own rating' do
            expect(json_response['works'].pluck('slug')).to eq([high_rating_work.slug, season.slug,
                                                                low_rating_work.slug])
          end
        end

        context 'when anonymous' do
          before { get '/api/v1/works', params: { user_rating: 'desc', limit: 100 } }

          it 'does not apply personal ratings' do
            expect(json_response['works'].pluck('slug')).to include(unrated_work.slug)
          end
        end
      end

      describe 'with_synopsis' do
        let!(:work_with_synopsis) { create(:work, synopsis: 'A great synopsis', global_rating: 4.0) }
        let!(:work_without_synopsis) { create(:work, synopsis: nil, global_rating: 4.0) }
        let!(:work_with_empty_synopsis) { create(:work, synopsis: '', global_rating: 4.0) }

        before { get '/api/v1/works', params: { with_synopsis: true } }

        it 'returns only works with a synopsis' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(work_with_synopsis.slug)
        end

        it 'does not return works without a synopsis' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).not_to include(work_without_synopsis.slug, work_with_empty_synopsis.slug)
        end
      end

      describe 'latest' do
        let!(:recent_work) { create(:work, release_date: '2024-06-01', global_rating: 4.0) }
        let!(:newest_work) { create(:work, release_date: '2025-01-01', global_rating: 4.0) }

        before { get '/api/v1/works', params: { latest: true } }

        it 'orders works by release_date desc' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs.index(newest_work.slug)).to be < slugs.index(recent_work.slug)
        end
      end

      describe 'combined filters' do
        let!(:matching_work) { create(:work, work_type: 'movie', global_rating: 4.0) }
        let!(:wrong_type) { create(:work, work_type: 'serie', global_rating: 3.0) }
        let!(:no_poster) { create(:work, work_type: 'movie', poster: nil, global_rating: 7.0) }
        let!(:no_rating) { create(:work, work_type: 'movie', global_rating: nil) }

        before do
          [matching_work, wrong_type, no_rating].each do |work|
            work.poster_image.attach(
              io: StringIO.new('poster'), filename: "#{work.slug}.jpg", content_type: 'image/jpeg'
            )
          end
          get '/api/v1/works', params: { work_type: 'movie', with_poster: true, with_top_rating: true }
        end

        it 'returns works matching all filters' do
          expect(json_response['works'].pluck('slug')).to include(matching_work.slug)
        end

        it 'excludes works that do not match all filters' do
          expect(json_response['works'].pluck('slug')).not_to include(
            wrong_type.slug, no_poster.slug, no_rating.slug
          )
        end
      end

      describe 'search when franchise works share the same title' do
        let(:franchise) { create(:franchise, name: 'One Piece') }
        let!(:manga) do
          create(:work, title: 'One Piece', work_type: 'manga', franchise: franchise, global_rating: 4.0)
        end
        let!(:anime) do
          create(:work, title: 'One Piece', work_type: 'anime', franchise: franchise, global_rating: nil)
        end
        let!(:serie) do
          create(:work, title: 'One Piece', work_type: 'serie', franchise: franchise, global_rating: nil)
        end

        it 'returns all matching works regardless of their rating' do
          get '/api/v1/works', params: { search: 'One Piece', latest: true }

          expect(json_response['works'].pluck('slug')).to contain_exactly(manga.slug, anime.slug, serie.slug)
        end

        it 'counts all matching works in pagination metadata' do
          get '/api/v1/works', params: { search: 'One Piece', latest: true }

          expect(json_response['meta']['count']).to eq(3)
        end

        it 'still excludes unrated works when filtering by top rating' do
          get '/api/v1/works', params: { search: 'One Piece', with_top_rating: true }

          expect(json_response['works'].pluck('slug')).to contain_exactly(manga.slug)
        end

        it 'still excludes unrated works when sorting by rating' do
          get '/api/v1/works', params: { search: 'One Piece', rating: 'desc' }

          expect(json_response['works'].pluck('slug')).to contain_exactly(manga.slug)
        end
      end

      describe 'search' do
        let!(:work_by_title) { create(:work, title: 'The Dark Knight', global_rating: 4.0) }
        let!(:work_by_slug) { create(:work, title: 'Random Movie', slug: 'batman-begins', global_rating: 4.0) }
        let!(:work_by_alt_title) {
          create(:work, title: 'Third Movie', alternative_titles: ['Batman Returns', 'Le Retour de Batman'],
                        global_rating: 4.0)
        }
        let!(:unrelated_work) do
          create(:work, title: 'Spider-Man', slug: 'spider-man', synopsis: 'A spider hero', global_rating: 4.0)
        end

        before do
          create(:work, title: 'Another Movie', synopsis: 'A story about Batman saving Gotham', global_rating: 4.0)
        end

        context 'when searching by title' do
          before { get '/api/v1/works', params: { search: 'Dark Knight' } }

          it 'returns works matching the title' do
            expect(json_response['works'].pluck('slug')).to include(work_by_title.slug)
          end

          it 'does not return unrelated works' do
            expect(json_response['works'].pluck('slug')).not_to include(unrelated_work.slug)
          end
        end

        context 'when searching by slug' do
          before { get '/api/v1/works', params: { search: 'batman-begins' } }

          it 'returns works matching the slug' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(work_by_slug.slug)
          end

          it 'does not return works that do not match the slug' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(unrelated_work.slug)
          end
        end

        context 'when searching by alternative title' do
          before { get '/api/v1/works', params: { search: 'Batman Returns' } }

          it 'returns works matching an alternative title' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(work_by_alt_title.slug)
          end

          it 'does not return works that do not match the alternative title' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(unrelated_work.slug)
          end
        end

        context 'when search is case insensitive' do
          before { get '/api/v1/works', params: { search: 'DARK KNIGHT' } }

          it 'returns works regardless of case' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(work_by_title.slug)
          end
        end

        context 'when combined with work_type filter' do
          before do
            create(:work, title: 'Batman Movie', slug: 'batman-movie-filter', work_type: 'movie', global_rating: 4.0)
            create(:work, title: 'Batman Serie', slug: 'batman-serie-filter', work_type: 'serie', global_rating: 4.0)
            get '/api/v1/works', params: { search: 'Batman', work_type: 'movie' }
          end

          it 'applies both search and work_type filters' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include('batman-movie-filter')
          end

          it 'does not return works that do not match both filters' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include('batman-serie-filter')
          end
        end

        context 'when combined with a genres filter' do
          let(:drama) { Genre.create!(name: 'Drama', slug: 'drama-search') }

          before do
            create(:work, title: 'Batman Drama', genres: [drama], global_rating: 4.0)
            create(:work, title: 'Batman Comedy', global_rating: 4.0)
            get '/api/v1/works', params: { search: 'batman drama', genres: drama.slug }
          end

          it 'returns works matching both the search and the genre, once' do
            expect(json_response['works'].pluck('title')).to eq(['Batman Drama'])
          end
        end

        context 'with a very long term' do
          before { get '/api/v1/works', params: { search: "Dark Knight#{' ' * 200}zzz" } }

          it 'truncates the term instead of failing' do
            expect(json_response['works'].pluck('slug')).to include(work_by_title.slug)
          end
        end

        context 'when searching in the synopsis' do
          before { get '/api/v1/works', params: { search: 'saving Gotham' } }

          it 'returns works whose synopsis matches' do
            expect(json_response['works'].pluck('title')).to include('Another Movie')
          end

          it 'does not return works whose synopsis does not match' do
            expect(json_response['works'].pluck('slug')).not_to include(unrelated_work.slug)
          end
        end

        context 'when searching words of a title in any order' do
          before do
            create(:work, title: 'Spy x Family', global_rating: 4.0)
            create(:work, title: 'Looney Tunes Cartoons', global_rating: 4.0)
            create(:work, title: 'Family Spies Story', synopsis: 'A spy saves his family', global_rating: 4.0)
          end

          it 'matches a title containing the words apart' do
            get '/api/v1/works', params: { search: 'Spy family' }

            expect(json_response['works'].pluck('title')).to include('Spy x Family')
          end

          it 'matches a title containing the words in another order' do
            get '/api/v1/works', params: { search: 'cartoons looney' }

            expect(json_response['works'].pluck('title')).to include('Looney Tunes Cartoons')
          end

          it 'ranks a title containing all the words before a synopsis containing them' do
            get '/api/v1/works', params: { search: 'Spy family' }

            expect(json_response['works'].first['title']).to eq('Spy x Family')
          end

          it 'does not match words spread across the title and the synopsis' do
            get '/api/v1/works', params: { search: 'Looney spy' }

            expect(json_response['works']).to be_empty
          end
        end

        context 'when punctuation differs between the term and the work' do
          before do
            create(:work, title: 'Crazy, Stupid, Love.', global_rating: 4.0)
            create(:work, title: 'Fast & Furious', global_rating: 4.0)
          end

          it 'matches a title with commas with a term without them' do
            get '/api/v1/works', params: { search: 'Crazy stupid' }

            expect(json_response['works'].pluck('title')).to include('Crazy, Stupid, Love.')
          end

          it 'matches a title with an ampersand with a term spelling "and"' do
            get '/api/v1/works', params: { search: 'Fast and furious' }

            expect(json_response['works'].first['title']).to eq('Fast & Furious')
          end
        end

        context 'when accents differ between the term and the work' do
          before do
            create(:work, title: 'Pokémon', slug: 'pokemon-title', global_rating: 4.0)
            create(:work, title: 'Alt Accent', alternative_titles: ['Le Château ambulant'], global_rating: 4.0)
            create(:work, title: 'Synopsis Accent', synopsis: '<p>Une histoire très étrange</p>', global_rating: 4.0)
          end

          it 'matches an accented title with an unaccented term' do
            get '/api/v1/works', params: { search: 'pokemon' }

            expect(json_response['works'].pluck('title')).to include('Pokémon')
          end

          it 'matches an accented alternative title' do
            get '/api/v1/works', params: { search: 'chateau' }

            expect(json_response['works'].pluck('title')).to include('Alt Accent')
          end

          it 'matches the synopsis regardless of accents' do
            get '/api/v1/works', params: { search: 'ETRANGE' }

            expect(json_response['works'].pluck('title')).to include('Synopsis Accent')
          end

          it 'ranks an exact unaccented title match first' do
            get '/api/v1/works', params: { search: 'Pokemon' }

            expect(json_response['works'].first['title']).to eq('Pokémon')
          end
        end

        context 'when the term only matches HTML markup of the synopsis' do
          before do
            create(:work, title: 'Markup Movie', synopsis: '<p><strong>Plain</strong> text</p>', global_rating: 4.0)
            get '/api/v1/works', params: { search: 'strong' }
          end

          it 'ignores HTML tags' do
            expect(json_response['works'].pluck('title')).not_to include('Markup Movie')
          end
        end

        context 'when ordering by relevance' do
          before do
            create(:work, title: 'Batman', slug: 'batman-exact', release_date: '2000-01-01', global_rating: 4.0)
            create(:work, title: 'Batman Forever', slug: 'batman-prefix', release_date: '2001-01-01',
                          global_rating: 4.0)
            create(:work, title: 'The Lego Batman Movie', slug: 'lego-batman', release_date: '2002-01-01',
                          global_rating: 4.0)
            get '/api/v1/works', params: { search: 'batman' }
          end

          let(:titles) { json_response['works'].pluck('title') }

          it 'ranks exact title, then title prefix, then title matches first' do
            expect(titles.first(3)).to eq(['Batman', 'Batman Forever', 'The Lego Batman Movie'])
          end

          it 'ranks alternative title and slug matches after title matches' do
            expect(titles[3..4]).to contain_exactly('Random Movie', 'Third Movie')
          end

          it 'ranks synopsis matches last' do
            expect(titles.last).to eq('Another Movie')
          end

          it 'counts every match in pagination metadata' do
            expect(json_response['meta']['count']).to eq(6)
          end
        end

        context 'when an explicit sort is requested' do
          before do
            create(:work, title: 'Batman', slug: 'batman-exact', global_rating: 4.0)
            get '/api/v1/works', params: { search: 'batman', sort_by: 'title', sort_order: 'desc' }
          end

          it 'keeps the requested order instead of relevance' do
            titles = json_response['works'].pluck('title')
            expect(titles).to eq(titles.sort.reverse)
          end
        end
      end

      describe 'status' do
        let!(:ongoing_work) { create(:work, status: 'ongoing', global_rating: 4.0) }
        let!(:finished_work) { create(:work, status: 'finished', global_rating: 4.0) }

        before { get '/api/v1/works', params: { status: 'ongoing' } }

        it 'returns works with the requested status' do
          expect(json_response['works'].pluck('slug')).to include(ongoing_work.slug)
        end

        it 'does not return works with another status' do
          expect(json_response['works'].pluck('slug')).not_to include(finished_work.slug)
        end
      end

      describe 'genres' do
        let!(:drama) { Genre.create!(name: 'Drama', slug: 'drama') }
        let!(:comedy) { Genre.create!(name: 'Comedy', slug: 'comedy') }
        let!(:drama_work) { create(:work, genres: [drama], global_rating: 4.0) }
        let!(:comedy_work) { create(:work, genres: [comedy], global_rating: 4.0) }

        before { get '/api/v1/works', params: { genres: drama.slug } }

        it 'accepts a scalar genre' do
          expect(json_response['works'].pluck('slug')).to include(drama_work.slug)
        end

        it 'filters out other genres for a scalar genre' do
          expect(json_response['works'].pluck('slug')).not_to include(comedy_work.slug)
        end

        it 'accepts multiple genres' do
          get '/api/v1/works', params: { genres: [drama.slug, comedy.slug] }

          expect(json_response['works'].pluck('slug')).to include(drama_work.slug, comedy_work.slug)
        end

        it 'returns every genre of the matching works' do
          drama_comedy_work = create(:work, genres: [drama, comedy])
          get '/api/v1/works', params: { genres: [drama.slug], limit: 100 }

          work = json_response['works'].find { |item| item['slug'] == drama_comedy_work.slug }
          expect(work['genres'].pluck('slug')).to contain_exactly('drama', 'comedy')
        end
      end

      describe 'countries' do
        let!(:french_work) { create(:work, original_language: 'FR', global_rating: 4.0) }
        let!(:japanese_work) { create(:work, original_language: 'JP', global_rating: 4.0) }

        before { get '/api/v1/works', params: { countries: 'FR' } }

        it 'accepts a scalar country' do
          expect(json_response['works'].pluck('slug')).to include(french_work.slug)
        end

        it 'filters out other countries for a scalar country' do
          expect(json_response['works'].pluck('slug')).not_to include(japanese_work.slug)
        end

        it 'accepts multiple countries' do
          get '/api/v1/works', params: { countries: ['FR', 'JP'] }

          expect(json_response['works'].pluck('slug')).to include(french_work.slug, japanese_work.slug)
        end
      end

      describe 'keywords' do
        let!(:music_work) { create(:work, keywords: ['music'], global_rating: 4.0) }
        let!(:capitalized_music_work) { create(:work, keywords: ['Music'], global_rating: 4.0) }
        let!(:school_work) { create(:work, keywords: ['school'], global_rating: 4.0) }

        before { get '/api/v1/works', params: { keywords: 'Music' } }

        it 'returns the works having the keyword whatever its case' do
          expect(json_response['works'].pluck('slug')).to contain_exactly(music_work.slug, capitalized_music_work.slug)
        end

        it 'accepts multiple keywords' do
          get '/api/v1/works', params: { keywords: ['music', 'school'] }

          expect(json_response['works'].pluck('slug')).to include(music_work.slug, school_work.slug)
        end

        it 'does not match a part of a keyword' do
          get '/api/v1/works', params: { keywords: ['musi'] }

          expect(json_response['works']).to be_empty
        end
      end

      describe 'min_rating' do
        let!(:great_work) { create(:work, global_rating: 8.5) }
        let!(:average_work) { create(:work, global_rating: 6.0) }

        before { get '/api/v1/works', params: { min_rating: 8 } }

        it 'returns works rated at least the minimum rating' do
          expect(json_response['works'].pluck('slug')).to include(great_work.slug)
        end

        it 'does not return works rated below the minimum rating' do
          expect(json_response['works'].pluck('slug')).not_to include(average_work.slug)
        end

        it 'ignores a minimum rating that is not a number' do
          unrated_work = create(:work, global_rating: nil)
          get '/api/v1/works', params: { min_rating: 'abc', limit: 100 }

          expect(json_response['works'].pluck('slug')).to include(unrated_work.slug)
        end
      end

      describe 'release year' do
        let!(:old_work) { create(:work, release_date: '1999-05-01', release_year: nil) }
        let!(:recent_work) { create(:work, release_date: '2021-05-01', release_year: nil) }
        let!(:year_only_work) { create(:work, release_date: nil, release_year: 2022) }

        before { get '/api/v1/works', params: { year_from: 2020, year_to: 2022 } }

        it 'returns works released within the years, from their release date' do
          expect(json_response['works'].pluck('slug')).to include(recent_work.slug)
        end

        it 'returns works released within the years, from their release year' do
          expect(json_response['works'].pluck('slug')).to include(year_only_work.slug)
        end

        it 'does not return works released outside the years' do
          expect(json_response['works'].pluck('slug')).not_to include(old_work.slug)
        end
      end

      describe 'hide_listed' do
        let(:user) { create(:user) }
        let!(:listed_work) { create(:work) }
        let!(:unlisted_work) { create(:work) }

        before { create(:list_work, list: create(:list, user: user), work: listed_work) }

        context 'when authenticated' do
          before do
            sign_in(user)
            get '/api/v1/works', params: { hide_listed: true, limit: 100 }
          end

          it 'does not return works in the lists of the current user' do
            expect(json_response['works'].pluck('slug')).not_to include(listed_work.slug)
          end

          it 'returns works out of the lists of the current user' do
            expect(json_response['works'].pluck('slug')).to include(unlisted_work.slug)
          end
        end

        context 'when anonymous' do
          before { get '/api/v1/works', params: { hide_listed: true, limit: 100 } }

          it 'ignores the filter' do
            expect(json_response['works'].pluck('slug')).to include(listed_work.slug)
          end
        end
      end
    end

    describe 'hidden content' do
      let!(:korean_movie) { create(:work, work_type: 'movie', original_language: 'ko') }
      let!(:korean_serie) { create(:work, work_type: 'serie', original_language: 'ko') }
      let(:hidden_content) { { movie: ['ko'] } }
      let(:slugs) { json_response['works'].pluck('slug') }

      context 'when the current user hides content' do
        before do
          sign_in(create(:user, hidden_content: hidden_content))
          get '/api/v1/works', params: { limit: 100 }
        end

        it 'does not return the hidden works' do
          expect(slugs).not_to include(korean_movie.slug)
        end

        it 'returns the same language for another work type' do
          expect(slugs).to include(korean_serie.slug)
        end
      end

      context 'when an admin asks for all the content' do
        before do
          sign_in(create(:user, :admin, hidden_content: hidden_content))
          get '/api/v1/works', params: { limit: 100, all_content: true }
        end

        it 'returns the hidden works' do
          expect(slugs).to include(korean_movie.slug)
        end
      end

      context 'when a user who is not admin asks for all the content' do
        before do
          sign_in(create(:user, hidden_content: hidden_content))
          get '/api/v1/works', params: { limit: 100, all_content: true }
        end

        it 'still hides the works' do
          expect(slugs).not_to include(korean_movie.slug)
        end
      end

      context 'when anonymous' do
        before { get '/api/v1/works', params: { limit: 100 } }

        it 'returns every work' do
          expect(slugs).to include(korean_movie.slug, korean_serie.slug)
        end
      end
    end

    describe 'list' do
      let(:user) { create(:user, hidden_content: { movie: ['ko'] }) }
      let(:list) { create(:list, user: user) }
      let(:drama) { Genre.create!(name: 'Drama', slug: 'drama') }
      let!(:first_added) { create(:work, title: 'Alpha', genres: [drama]) }
      let!(:last_added) { create(:work, title: 'Zulu') }
      let!(:hidden_work) { create(:work, title: 'Mike', work_type: 'movie', original_language: 'ko') }
      let!(:unlisted_work) { create(:work) }
      let(:slugs) { json_response['works'].pluck('slug') }

      before do
        create(:list_work, list: list, work: first_added, created_at: 3.days.ago)
        create(:list_work, list: list, work: hidden_work, created_at: 2.days.ago)
        create(:list_work, list: list, work: last_added, created_at: 1.day.ago)
        create(:list_work, list: create(:list, user: user), work: unlisted_work)
      end

      context 'when the list belongs to the current user' do
        before do
          sign_in(user)
          get '/api/v1/works', params: { list: list.slug, limit: 100 }
        end

        it 'returns the works of the list, including the content hidden by the preferences' do
          expect(slugs).to contain_exactly(first_added.slug, hidden_work.slug, last_added.slug)
        end

        it 'orders the latest added works first' do
          expect(slugs).to eq([last_added.slug, hidden_work.slug, first_added.slug])
        end

        it 'counts the works of the list' do
          expect(json_response['meta']['count']).to eq(3)
        end
      end

      context 'when sorting by the date added to the list' do
        before do
          sign_in(user)
          get '/api/v1/works', params: { list: list.slug, sort_by: 'added_at', sort_order: 'asc' }
        end

        it 'orders the first added works first' do
          expect(slugs).to eq([first_added.slug, hidden_work.slug, last_added.slug])
        end
      end

      context 'when sorting by another column' do
        before do
          sign_in(user)
          get '/api/v1/works', params: { list: list.slug, sort_by: 'title', sort_order: 'desc' }
        end

        it 'orders the works by that column' do
          expect(slugs).to eq([last_added.slug, hidden_work.slug, first_added.slug])
        end
      end

      context 'when filtering the list' do
        before do
          sign_in(user)
          get '/api/v1/works', params: { list: list.slug, genres: ['drama'] }
        end

        it 'returns the works of the list matching the filters' do
          expect(slugs).to eq([first_added.slug])
        end
      end

      context 'when hiding the listed works' do
        before do
          sign_in(user)
          get '/api/v1/works', params: { list: list.slug, hide_listed: true }
        end

        it 'ignores the filter' do
          expect(slugs).to contain_exactly(first_added.slug, hidden_work.slug, last_added.slug)
        end
      end

      context 'when the list belongs to another user' do
        before do
          sign_in(create(:user))
          get '/api/v1/works', params: { list: list.slug }
        end

        it_behaves_like 'not_found status'
      end

      context 'when anonymous' do
        before { get '/api/v1/works', params: { list: list.slug } }

        it_behaves_like 'unauthorized status'
      end
    end

    describe 'sorting' do
      def sorted_slugs(**params)
        get '/api/v1/works', params: { sort_by: 'global_rating', **params }
        response.parsed_body['works'].pluck('slug')
      end

      let!(:alpha) { create(:work, title: 'Alpha', global_rating: 2, release_date: '2020-01-01') }
      let!(:zulu) { create(:work, title: 'Zulu', global_rating: 5, release_date: '2025-01-01') }
      let!(:unrated) { create(:work, global_rating: nil) }

      it 'sorts an allowed column ascending by default' do
        get '/api/v1/works', params: { sort_by: 'title' }

        expect(json_response['works'].pluck('title')).to eq(json_response['works'].pluck('title').sort)
      end

      it 'sorts an allowed column descending' do
        get '/api/v1/works', params: { sort_by: 'title', sort_order: 'desc' }

        expect(json_response['works'].pluck('title')).to eq(json_response['works'].pluck('title').sort.reverse)
      end

      it 'keeps works without a value last when sorting descending' do
        get '/api/v1/works', params: { sort_by: 'global_rating', sort_order: 'desc' }

        expect(json_response['works'].pluck('slug').last).to eq(unrated.slug)
      end

      it 'sorts titles regardless of case, accents and punctuation' do
        ['GOD EATER Movie', 'Gachiakuta', 'God Eater', 'Ébène'].each { |title| create(:work, title: title) }
        get '/api/v1/works', params: { sort_by: 'title', limit: 100 }

        expect(json_response['works'].pluck('title') & ['Ébène', 'Gachiakuta', 'God Eater', 'GOD EATER Movie'])
          .to eq(['Ébène', 'Gachiakuta', 'God Eater', 'GOD EATER Movie'])
      end

      it 'keeps the same order between pages for equal values' do
        create_list(:work, 4, global_rating: 3)
        all_slugs = sorted_slugs(limit: 100)

        expect((1..all_slugs.size.fdiv(2).ceil).flat_map { |page| sorted_slugs(limit: 2, page: page) }).to eq(all_slugs)
      end

      it 'sorts by the latest update' do
        alpha.update!(updated_at: 1.minute.from_now)
        get '/api/v1/works', params: { sort_by: 'updated_at', sort_order: 'desc' }

        expect(json_response['works'].first['slug']).to eq(alpha.slug)
      end

      it 'falls back to release date descending for a forbidden column' do
        get '/api/v1/works', params: { sort_by: 'created_at', sort_order: 'asc' }

        dates = json_response['works'].pluck('release_date').compact
        expect(dates).to eq(dates.sort.reverse)
      end

      it 'sorts ratings ascending when requested' do
        get '/api/v1/works', params: { rating: 'asc' }

        slugs = json_response['works'].pluck('slug')
        expect(slugs.index(alpha.slug)).to be < slugs.index(zulu.slug)
      end

      it 'sorts ratings descending for any other rating value' do
        get '/api/v1/works', params: { rating: 'desc' }

        slugs = json_response['works'].pluck('slug')
        expect(slugs.index(zulu.slug)).to be < slugs.index(alpha.slug)
      end

      it 'does not include unrated works when sorting by rating' do
        get '/api/v1/works', params: { rating: 'desc' }

        slugs = json_response['works'].pluck('slug')
        expect(slugs).not_to include(unrated.slug)
      end
    end
  end

  describe '#GET /api/v1/works caching' do
    include_context 'with public cache'

    let!(:work) { create(:work, title: 'Original') }

    before { get '/api/v1/works' }

    context 'when signed out' do
      before do
        work.update_column(:title, 'Changed without saving') # rubocop:disable Rails/SkipsModelValidations
        get '/api/v1/works'
      end

      it 'returns the cached works' do
        expect(json_response['works'].pluck('title')).to eq(['Original'])
      end
    end

    context 'when signed out and a work was saved since' do
      before do
        work.update!(title: 'Renamed')
        travel(PublicCache::VERSION_EXPIRES_IN + 1.second)
        get '/api/v1/works'
      end

      it 'returns the saved works' do
        expect(json_response['works'].pluck('title')).to eq(['Renamed'])
      end
    end

    context 'when signed in' do
      include_context 'with authenticated user'

      before do
        work.update_column(:title, 'Changed without saving') # rubocop:disable Rails/SkipsModelValidations
        get '/api/v1/works'
      end

      it 'returns fresh works' do
        expect(json_response['works'].pluck('title')).to eq(['Changed without saving'])
      end
    end

    context 'when signed out with other filters' do
      before { get '/api/v1/works', params: { work_type: 'manga' } }

      it 'does not return the works cached for other filters' do
        expect(json_response['works']).to eq([])
      end
    end

    context 'when signed out after a signed in user hiding content' do
      let(:hiding_user) { create(:user, hidden_content: { serie: ['other'] }) }

      before do
        create(:work, title: 'Hidden serie', work_type: 'serie', original_language: 'it')
        travel(PublicCache::VERSION_EXPIRES_IN + 1.second)
        sign_in(hiding_user)
        get '/api/v1/works'
        reset! # a new visitor, without the session cookie of the signed in user
        get '/api/v1/works'
      end

      it 'does not return the response of the signed in user' do
        expect(json_response['works'].pluck('title')).to contain_exactly('Original', 'Hidden serie')
      end
    end

    context 'when signed out with a free text search' do
      before do
        get '/api/v1/works', params: { search: 'original' }
        work.update_column(:title, 'Original changed') # rubocop:disable Rails/SkipsModelValidations
        get '/api/v1/works', params: { search: 'original' }
      end

      it 'returns fresh works' do
        expect(json_response['works'].pluck('title')).to eq(['Original changed'])
      end
    end
  end

  describe '#GET /api/v1/works/:id' do
    let!(:work) { create(:work) }

    context 'when the work has empty fields' do
      let!(:work) do
        create(:work, work_type: 'manga', release_year: nil, chapter_count: nil, episode_count: nil,
                      original_language: nil, status: nil, poster: nil, banner: nil, synopsis: nil)
      end

      let(:nullable_fields) do
        ['chapter_count', 'episode_count', 'global_rating', 'original_language', 'parent_work_id', 'release_year',
         'season_number', 'status', 'synopsis', 'poster', 'banner', 'user_rating', 'user_watch_date', 'parent_work',
         'franchise', 'unit_count_updated_on', 'runtime', 'user_watch_count', 'user_list_status',
         'user_release_alert', 'user_main_list_status']
      end

      before { get "/api/v1/works/#{work.slug}" }

      it 'renders them as null instead of an empty string' do
        expect(json_response.values_at(*nullable_fields)).to all(be_nil)
      end

      it 'renders empty credits and keywords' do
        expect(json_response.values_at('cast_members', 'crew_members', 'keywords')).to eq([[], [], []])
      end
    end

    context 'when the work has a runtime, credits and keywords' do
      let(:cast_members) { [{ 'name' => 'Keanu Reeves', 'character' => 'Neo', 'photo' => nil }] }
      let(:crew_members) { [{ 'name' => 'Lana Wachowski', 'job' => 'director' }] }
      let!(:work) do
        create(:work, runtime: 136, cast_members: cast_members, crew_members: crew_members, keywords: ['dystopia'])
      end

      before { get "/api/v1/works/#{work.slug}" }

      it 'returns them, with the slug of the page of each cast member' do
        expect(json_response.slice('runtime', 'cast_members', 'crew_members', 'keywords')).to eq(
          'runtime' => 136, 'cast_members' => [cast_members.first.merge('slug' => 'keanu-reeves')],
          'crew_members' => crew_members, 'keywords' => ['dystopia']
        )
      end
    end

    context 'when the work is a season without credits of its own' do
      let(:main_work) do
        create(:work, work_type: 'serie', runtime: 45, keywords: ['dragon'],
                      cast_members: [{ 'name' => 'Emilia Clarke', 'character' => 'Daenerys', 'photo' => nil }],
                      crew_members: [{ 'name' => 'David Benioff', 'job' => 'creator' }])
      end
      let!(:work) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

      before do
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the runtime, credits and keywords of its main work' do
        expect(json_response.slice('runtime', 'cast_members', 'crew_members', 'keywords'))
          .to eq(WorkSerializer.render_as_hash(main_work, view: :show)
                               .slice(:runtime, :cast_members, :crew_members, :keywords).deep_stringify_keys)
      end
    end

    context 'when the work exists' do
      before { get "/api/v1/works/#{work.slug}" }

      it 'returns a successful status' do
        expect(response).to have_http_status(:ok)
      end

      it 'returns the work using its slug and the show view' do
        expect(json_response).to include('slug' => work.slug, 'seasons' => be_an(Array))
      end

      it 'returns child works as seasons' do
        season = create(:work, parent_work: work, season_number: 1, episode_count: 12)
        get "/api/v1/works/#{work.slug}"

        expect(json_response['seasons']).to include(
          hash_including('slug' => season.slug, 'season_number' => 1, 'episode_count' => 12)
        )
      end
    end

    context 'when the work belongs to a franchise' do
      let(:franchise) { create(:franchise) }
      let!(:work) { create(:work, franchise: franchise) }
      let!(:other_work) { create(:work, franchise: franchise) }

      before { get "/api/v1/works/#{work.slug}" }

      it 'returns its own franchise' do
        expect(json_response['franchise']).to include('slug' => franchise.slug, 'inherited' => false)
      end

      it 'returns the other works of the franchise' do
        expect(json_response['franchise']['works'].pluck('slug')).to eq([other_work.slug])
      end
    end

    context 'when the work is a season of a work belonging to a franchise' do
      let(:franchise) { create(:franchise) }
      let(:main_work) { create(:work, work_type: 'serie', franchise: franchise) }
      let!(:other_work) { create(:work, franchise: franchise) }
      let!(:work) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

      before { get "/api/v1/works/#{work.slug}" }

      it 'returns the franchise of its main work as inherited' do
        expect(json_response['franchise']).to include('slug' => franchise.slug, 'inherited' => true)
      end

      it 'returns the other works of the franchise, without its main work' do
        expect(json_response['franchise']['works'].pluck('slug')).to eq([other_work.slug])
      end
    end

    context 'when the current user rated the other works of the franchise' do
      include_context 'with authenticated user'

      let(:franchise) { create(:franchise) }
      let!(:work) { create(:work, franchise: franchise) }
      let!(:rated_work) { create(:work, franchise: franchise) }
      let!(:unrated_work) { create(:work, franchise: franchise) }

      before do
        create(:work_rating, user: user, work: rated_work, score: 8)
        create(:work_rating, user: user, work: work, score: 6)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the user rating of each other work of the franchise' do
        expect(json_response['franchise']['works'].to_h { |other| other.values_at('slug', 'user_rating') })
          .to eq(rated_work.slug => 8.0, unrated_work.slug => nil)
      end

      it 'still returns the user rating of the work itself' do
        expect(json_response['user_rating']).to eq(6.0)
      end
    end

    context 'when the current user rated a season of the work' do
      include_context 'with authenticated user'

      let!(:work) { create(:work, work_type: 'serie') }
      let!(:rated_season) { create(:work, work_type: 'serie', parent_work: work, season_number: 1) }

      before do
        create(:work, work_type: 'serie', parent_work: work, season_number: 2)
        create(:work_rating, user: user, work: rated_season, score: 7)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the user rating of each season' do
        expect(json_response['seasons'].to_h { |season| season.values_at('season_number', 'user_rating') })
          .to eq(1 => 7.0, 2 => nil)
      end
    end

    context 'when the seasons of the work are shown without user' do
      before do
        create(:work, work_type: 'serie', parent_work: work, season_number: 1)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns null user ratings for the seasons' do
        expect(json_response['seasons'].first['user_rating']).to be_nil
      end
    end

    context 'when the current user tracks their progression in the work' do
      include_context 'with authenticated user'

      let!(:work) { create(:work, work_type: 'manga', chapter_count: 120) }

      before do
        create(:work_progress, user: user, work: work, current_unit: 30)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the user progression' do
        expect(json_response['user_progress']).to eq(
          'current_unit' => 30, 'total' => 120, 'unit' => 'chapter', 'percentage' => 25
        )
      end
    end

    context 'when the current user tracks their progression in the seasons of the work' do
      include_context 'with authenticated user'

      let!(:work) { create(:work, work_type: 'serie', episode_count: nil) }

      before do
        season = create(:work, work_type: 'serie', parent_work: work, season_number: 1, episode_count: 10)
        create(:work_progress, user: user, work: season, current_unit: 10)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the progression summed over the seasons' do
        expect(json_response['user_progress']).to include(
          'current_unit' => 10, 'total' => 10, 'completed_seasons' => 1, 'seasons_count' => 1
        )
      end
    end

    context 'when the current user finished a season of the work' do
      include_context 'with authenticated user'

      let!(:work) { create(:work, work_type: 'serie') }
      let!(:finished_season) do
        create(:work, work_type: 'serie', parent_work: work, season_number: 1, episode_count: 10)
      end

      before do
        create(:work, work_type: 'serie', parent_work: work, season_number: 2, episode_count: 10)
        create(:work_progress, user: user, work: finished_season, current_unit: 10)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the seasons with their watched status' do
        expect(json_response['seasons'].to_h { |season| [season['season_number'], season['watched']] })
          .to eq(1 => true, 2 => false)
      end
    end

    context 'when the work is shown without user' do
      before do
        create(:work, work_type: 'serie', parent_work: work, season_number: 1)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns null statuses for the seasons' do
        expect(json_response['seasons'].first.values_at('watched', 'to_watch')).to eq([nil, nil])
      end
    end

    context 'when the current user has a watch date for the work' do
      include_context 'with authenticated user'

      before do
        create(:work_watch_date, user: user, work: work, year: 2019, month: 7)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the user watch date' do
        expect(json_response['user_watch_date']).to eq('year' => 2019, 'month' => 7, 'day' => nil)
      end
    end

    context 'when the work is in the "Vu" list of the current user' do
      include_context 'with authenticated user'

      before do
        create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: work)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the list status' do
        expect(json_response['user_list_status']).to eq(List::WATCHED_SLUG)
      end

      it 'returns a watch count of 1 by default' do
        expect(json_response['user_watch_count']).to eq(1)
      end
    end

    context 'when the current user watched the work several times' do
      include_context 'with authenticated user'

      before do
        create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: work)
        create(:work_watch_count, user: user, work: work, count: 3)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the saved watch count' do
        expect(json_response['user_watch_count']).to eq(3)
      end
    end

    context 'when a work watched several times is put back in the "À voir" list' do
      include_context 'with authenticated user'

      before do
        create(:work_watch_count, user: user, work: work, count: 2)
        create(:list_work, list: user.lists.find_by!(slug: List::TO_WATCH_SLUG), work: work)
        get "/api/v1/works/#{work.slug}"
      end

      it 'keeps the watch count' do
        expect(json_response.values_at('user_list_status', 'user_watch_count')).to eq([List::TO_WATCH_SLUG, 2])
      end
    end

    context 'when the work was never watched by the current user' do
      include_context 'with authenticated user'

      before { get "/api/v1/works/#{work.slug}" }

      it 'returns no user watch count' do
        expect(json_response['user_watch_count']).to be_nil
      end
    end

    context 'when the work is upcoming' do
      let!(:work) { create(:work, status: 'upcoming', release_date: 1.month.from_now.to_date) }

      before { get "/api/v1/works/#{work.slug}" }

      it 'tells that a release alert can be asked' do
        expect(json_response['upcoming_release']).to be(true)
      end
    end

    context 'when the work is released' do
      before { get "/api/v1/works/#{work.slug}" }

      it 'tells that no release alert can be asked' do
        expect(json_response['upcoming_release']).to be(false)
      end
    end

    context 'when the main work of a season is in the "Vu" list of the current user' do
      include_context 'with authenticated user'

      let(:main_work) { create(:work, work_type: 'serie') }
      let!(:work) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 2) }

      before do
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)
        create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: main_work)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the list status of the main work' do
        expect(json_response['user_main_list_status']).to eq(List::WATCHED_SLUG)
      end
    end

    context 'when the current user asked a release alert for the work' do
      include_context 'with authenticated user'

      let!(:work) { create(:release_alert, user: user).work }

      before { get "/api/v1/works/#{work.slug}" }

      it 'returns the alert' do
        expect(json_response['user_release_alert']).to be(true)
      end
    end

    context 'when the current user asked no release alert for the work' do
      include_context 'with authenticated user'

      before do
        create(:release_alert, work: work.tap { it.update!(status: 'upcoming', release_date: 1.month.from_now) })
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns no alert' do
        expect(json_response['user_release_alert']).to be(false)
      end
    end

    context 'when another user has a watch date for the work' do
      include_context 'with authenticated user'

      before do
        create(:work_watch_date, work: work)
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns no user watch date' do
        expect(json_response['user_watch_date']).to be_nil
      end
    end

    context 'when the current user has no progression in the work' do
      include_context 'with authenticated user'

      before { get "/api/v1/works/#{work.slug}" }

      it 'returns no user progression' do
        expect(json_response['user_progress']).to be_nil
      end
    end

    context 'when the work does not exist' do
      before { get '/api/v1/works/unknown' }

      it 'returns not found' do
        expect(response).to have_http_status(:not_found)
      end

      it 'returns a not found error' do
        expect(json_response['errors']).to eq(['not found'])
      end
    end

    context 'when signed out and the work was cached' do
      include_context 'with public cache'

      let!(:work) { create(:work, title: 'Original') }

      before do
        get "/api/v1/works/#{work.slug}"
        work.update_column(:title, 'Changed without saving') # rubocop:disable Rails/SkipsModelValidations
        get "/api/v1/works/#{work.slug}"
      end

      it 'returns the cached work' do
        expect(json_response['title']).to eq('Original')
      end
    end

    context 'when signed out and the work did not exist yet' do
      include_context 'with public cache'

      before do
        get '/api/v1/works/created-later'
        create(:work, slug: 'created-later')
        get '/api/v1/works/created-later'
      end

      it 'returns the created work' do
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe 'mutation authorization' do
    let!(:work) { create(:work) }

    shared_examples 'an admin-only endpoint' do
      it 'returns unauthorized for an anonymous request' do
        request

        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns unauthorized for a non-admin user' do
        sign_in(create(:user))

        request

        expect(response).to have_http_status(:unauthorized)
      end
    end

    describe '#POST /api/v1/works' do
      subject(:request) { post '/api/v1/works', params: { title: 'New', work_type: 'movie' } }

      it_behaves_like 'an admin-only endpoint'
    end

    describe '#PATCH /api/v1/works/:id' do
      subject(:request) { patch "/api/v1/works/#{work.slug}", params: { title: 'Changed' } }

      it_behaves_like 'an admin-only endpoint'
    end

    describe '#DELETE /api/v1/works/:id' do
      subject(:request) { delete "/api/v1/works/#{work.slug}" }

      it_behaves_like 'an admin-only endpoint'
    end
  end

  describe 'authenticated admin mutations' do
    include_context 'with authenticated admin'

    let!(:existing_genre) { Genre.create!(name: 'Drama', slug: 'drama') }

    describe '#POST /api/v1/works' do
      context 'with valid params' do
        subject(:request) { post '/api/v1/works', params: params }

        let(:params) do
          {
            title: 'New Work', slug: 'new-work', work_type: 'movie', status: 'ongoing',
            alternative_titles: ['Alternate'], genre_ids: [existing_genre.id], release_year: 2024
          }
        end
        let(:work) { Work.find_by!(slug: 'new-work') }

        it 'creates a work' do
          expect { request }.to change(Work, :count).by(1)
        end

        it 'returns a created status' do
          request

          expect(response).to have_http_status(:created)
        end

        it 'persists the permitted attributes' do
          request

          expect(work).to have_attributes(
            source: 'manual', status: 'ongoing', alternative_titles: ['Alternate'], release_year: 2024
          )
        end

        it 'assigns the genres' do
          request

          expect(work.genres).to contain_exactly(existing_genre)
        end

        it 'returns the created work' do
          request

          expect(json_response['slug']).to eq(work.slug)
          expect(json_response['release_year']).to eq(2024)
        end
      end

      context 'with custom genres' do
        before do
          post '/api/v1/works', params: {
            title: 'Custom Genres', work_type: 'serie', custom_genres: 'Sci Fi, Sci Fi, Mystery'
          }
        end

        it 'returns a created status' do
          expect(response).to have_http_status(:created)
        end

        it 'creates and assigns unique custom genres' do
          expect(Work.find_by!(title: 'Custom Genres').genres.pluck(:name)).to contain_exactly('Sci Fi', 'Mystery')
        end
      end

      context 'when prefilled from TMDB' do
        before do
          post '/api/v1/works', params: { title: 'Dune', work_type: 'movie', tmdb_id: 438_631, tmdb_rating: 7.8 }
        end

        it 'keeps the TMDB id and source so the next sync updates the work' do
          expect(Work.find_by!(title: 'Dune')).to have_attributes(source: 'tmdb', tmdb_id: 438_631)
        end

        it 'includes the TMDB rating in the global rating' do
          expect(json_response['global_rating']).to eq(7.8)
        end

        it 'links the movie to the franchise of its TMDB collection in background' do
          expect(TmdbFranchiseLinkJob).to have_been_enqueued.with(work_ids: [Work.find_by!(title: 'Dune').id])
        end

        it 'does not import seasons for a movie' do
          expect(TmdbSeasonsImportJob).not_to have_been_enqueued
        end
      end

      context 'when an excluded work is added again' do
        let!(:excluded_show) { create(:excluded_work, source: 'tmdb_tv', external_id: 70_523) }
        let!(:excluded_movie) { create(:excluded_work, source: 'tmdb_movie', external_id: 70_523) }

        before { post '/api/v1/works', params: { title: 'Dark', work_type: 'serie', tmdb_id: 70_523 } }

        it 'removes it from the exclusion list so the imports update it again' do
          expect(ExcludedWork.exists?(excluded_show.id)).to be(false)
        end

        it 'keeps the exclusion of the movie sharing its TMDB id' do
          expect(ExcludedWork.exists?(excluded_movie.id)).to be(true)
        end
      end

      context 'when a TV show is prefilled from TMDB' do
        before { post '/api/v1/works', params: { title: 'Dark', work_type: 'serie', tmdb_id: 70_523 } }

        it 'imports its seasons in background' do
          expect(TmdbSeasonsImportJob).to have_been_enqueued.with(work_id: Work.find_by!(title: 'Dark').id)
        end
      end

      context 'when an anime is prefilled from TMDB' do
        before { post '/api/v1/works', params: { title: 'Frieren', work_type: 'anime', tmdb_id: 209_867 } }

        it 'imports its seasons in background' do
          expect(TmdbSeasonsImportJob).to have_been_enqueued.with(work_id: Work.find_by!(title: 'Frieren').id)
        end
      end

      context 'when a Japanese work is prefilled from TMDB' do
        before do
          params = { title: 'Frieren', work_type: 'anime', tmdb_id: 209_867, original_language: 'ja' }
          post '/api/v1/works', params: params
        end

        it 'adds its romaji titles in background' do
          expect(TmdbRomajiTitlesJob).to have_been_enqueued.with(work_id: Work.find_by!(title: 'Frieren').id)
        end
      end

      context 'when a TV show is created without TMDB id' do
        before { post '/api/v1/works', params: { title: 'Manual show', work_type: 'serie' } }

        it 'does not import its seasons' do
          expect(TmdbSeasonsImportJob).not_to have_been_enqueued
        end
      end

      context 'when prefilled from AniList' do
        before do
          post '/api/v1/works', params: {
            title: 'Solo Leveling', work_type: 'manhwa', anilist_id: 105_398, anilist_rating: 8.4
          }
        end

        it 'keeps the AniList id and source so the next sync updates the work' do
          expect(Work.find_by!(title: 'Solo Leveling')).to have_attributes(source: 'anilist', anilist_id: 105_398)
        end
      end

      context 'with invalid attributes' do
        before { post '/api/v1/works', params: { title: '', work_type: 'movie' } }

        it 'returns an unprocessable status' do
          expect(response).to have_http_status(:unprocessable_content)
        end

        it 'returns validation errors' do
          expect(json_response['errors']).to be_present
        end
      end
    end

    describe '#PATCH /api/v1/works/:id' do
      let!(:work) { create(:work, title: 'Before') }

      context 'with valid params' do
        let!(:other_genre) { Genre.create!(name: 'Comedy', slug: 'comedy') }

        before do
          work.genres = [existing_genre]
          patch "/api/v1/works/#{work.slug}", params: { title: 'After', genre_ids: [other_genre.id] }
        end

        it 'returns a successful status' do
          expect(response).to have_http_status(:ok)
        end

        it 'updates the work' do
          expect(work.reload.title).to eq('After')
        end

        it 'replaces its genres' do
          expect(work.reload.genres).to contain_exactly(other_genre)
        end

        it 'returns the updated work' do
          expect(json_response['title']).to eq('After')
        end
      end

      context 'with a number of chapters and its update date' do
        let!(:work) { create(:work, work_type: 'manga', chapter_count: nil) }

        before do
          patch "/api/v1/works/#{work.slug}", params: { chapter_count: 120, unit_count_updated_on: '2026-12-01' }
        end

        it 'returns the update date of the number of chapters' do
          expect(json_response).to include('chapter_count' => 120, 'unit_count_updated_on' => '2026-12-01')
        end
      end

      context 'with a runtime' do
        before { patch "/api/v1/works/#{work.slug}", params: { runtime: 98 } }

        it 'saves it' do
          expect(work.reload.runtime).to eq(98)
        end

        it 'keeps the next runtime syncs from changing it' do
          expect(work.reload.runtime_synced_at).to be_present
        end
      end

      context 'with a cast and a crew, as JSON strings of a multipart form' do
        let(:cast) { [{ id: 6384, name: ' Keanu Reeves ', character: 'Neo', slug: 'keanu-reeves' }, { name: '' }] }
        let(:crew) { [{ name: 'Lana Wachowski', job: 'director' }, { name: 'Someone', job: 'producer' }] }

        before do
          patch "/api/v1/works/#{work.slug}", params: { cast_members: cast.to_json, crew_members: crew.to_json }
        end

        it 'saves the named cast members with the known keys only' do
          expect(work.reload.cast_members).to eq(
            [{ 'id' => 6384, 'name' => 'Keanu Reeves', 'original_name' => nil, 'character' => 'Neo', 'photo' => nil }]
          )
        end

        it 'saves the crew members with a known job only' do
          expect(work.reload.crew_members)
            .to eq([{ 'name' => 'Lana Wachowski', 'original_name' => nil, 'job' => 'director' }])
        end

        it 'keeps the next syncs from changing them' do
          expect(work.reload.credits_edited_at).to be_present
        end
      end

      context 'with keywords' do
        before { patch "/api/v1/works/#{work.slug}", params: { keywords: [' heist ', 'heist', ''] } }

        it 'saves them stripped and unique' do
          expect(work.reload.keywords).to eq(['heist'])
        end

        it 'keeps the next syncs from changing them' do
          expect(work.reload.keywords_edited_at).to be_present
        end
      end

      context 'with an unchanged cast' do
        let(:cast) { [{ 'id' => 1, 'name' => 'Actor', 'original_name' => nil, 'character' => nil, 'photo' => nil }] }
        let!(:work) { create(:work, cast_members: cast) }

        before { patch "/api/v1/works/#{work.slug}", params: { cast_members: cast.to_json } }

        it 'does not mark it as edited' do
          expect(work.reload.credits_edited_at).to be_nil
        end
      end

      context 'with an unreadable cast' do
        let!(:work) { create(:work, cast_members: [{ 'name' => 'Actor' }]) }

        before { patch "/api/v1/works/#{work.slug}", params: { cast_members: '{not json' } }

        it 'keeps the cast' do
          expect(work.reload.cast_members).to eq([{ 'name' => 'Actor' }])
        end
      end

      it 'keeps existing genres when no genre ids are supplied' do
        work.genres = [existing_genre]

        patch "/api/v1/works/#{work.slug}", params: { title: 'After' }

        expect(work.reload.genres).to contain_exactly(existing_genre)
      end

      context 'with invalid attributes' do
        before { patch "/api/v1/works/#{work.slug}", params: { title: '' } }

        it 'returns an unprocessable status' do
          expect(response).to have_http_status(:unprocessable_content)
        end

        it 'does not update the work' do
          expect(work.reload.title).to eq('Before')
        end

        it 'returns validation errors' do
          expect(json_response['errors']).to be_present
        end
      end

      context 'when a TMDB id is given to a TV show' do
        let!(:show) { create(:work, title: 'Dark', work_type: 'serie', tmdb_id: nil) }

        it 'imports its seasons in background' do
          patch "/api/v1/works/#{show.slug}", params: { tmdb_id: 70_523 }
          expect(TmdbSeasonsImportJob).to have_been_enqueued.with(work_id: show.id)
        end

        it 'does not import its seasons again when its TMDB id is unchanged' do
          show.update!(tmdb_id: 70_523)
          patch "/api/v1/works/#{show.slug}", params: { title: 'Dark (2017)' }
          expect(TmdbSeasonsImportJob).not_to have_been_enqueued
        end
      end

      it 'returns not found for an unknown slug' do
        patch '/api/v1/works/unknown', params: { title: 'After' }

        expect(response).to have_http_status(:not_found)
      end
    end

    describe '#DELETE /api/v1/works/:id' do
      let!(:work) { create(:work) }

      it 'deletes the work' do
        expect { delete "/api/v1/works/#{work.slug}" }.to change(Work, :count).by(-1)
      end

      it 'returns no content' do
        delete "/api/v1/works/#{work.slug}"

        expect(response).to have_http_status(:no_content)
      end

      it 'returns not found for an unknown slug' do
        delete '/api/v1/works/unknown'

        expect(response).to have_http_status(:not_found)
      end

      context 'when excluded from the imports' do
        let!(:work) { create(:work, work_type: 'serie', tmdb_id: 1399, anilist_id: 30_013) }

        before { delete "/api/v1/works/#{work.slug}", params: { exclude_from_import: true } }

        it 'excludes its TMDB id' do
          expect(ExcludedWork.tmdb_tv.pluck(:external_id)).to eq([1399])
        end

        it 'excludes its AniList id' do
          expect(ExcludedWork.anilist.pluck(:external_id)).to eq([30_013])
        end

        it 'keeps its title' do
          expect(ExcludedWork.distinct.pluck(:title)).to eq([work.title])
        end
      end

      it 'does not exclude the work from the imports by default' do
        work.update!(tmdb_id: 1399)
        expect { delete "/api/v1/works/#{work.slug}" }.not_to change(ExcludedWork, :count)
      end

      context 'when destruction fails' do
        before do
          allow(Work).to receive(:includes)
            .with(:genres, :franchise, parent_work: :franchise)
            .and_return(Work)
          allow(Work).to receive(:find_by).with(slug: work.slug).and_return(work)
          allow(work).to receive(:destroy) do
            work.errors.add(:base, 'Cannot delete work')
            false
          end

          delete "/api/v1/works/#{work.slug}"
        end

        it 'returns an unprocessable status' do
          expect(response).to have_http_status(:unprocessable_content)
        end

        it 'returns validation errors' do
          expect(json_response['errors']).to include('Cannot delete work')
        end

        it 'does not exclude the work from the imports' do
          work.update!(tmdb_id: 1399)
          delete "/api/v1/works/#{work.slug}", params: { exclude_from_import: true }
          expect(ExcludedWork.count).to eq(0)
        end
      end
    end
  end
end
