# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::WorksController do
  describe '#GET /api/v1/works' do
    before do
      create_list(:work, 10)
      get '/api/v1/works', params: { page: 1, limit: 5 }
    end

    it_behaves_like 'successful status'
    it_behaves_like 'json content type'

    it 'returns works ordered by release date' do
      expect(json_response['works'].first['release_date']).to be >= json_response['works'].last['release_date']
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
        let!(:movie) { create(:work, work_type: 'movie') }
        let!(:serie) { create(:work, work_type: 'serie') }
        let!(:anime) { create(:work, work_type: 'anime') }
        let!(:manga) { create(:work, work_type: 'manga') }

        before { get '/api/v1/works', params: { work_type: } }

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
      end

      describe 'with_poster' do
        let!(:work_with_poster) { create(:work) }
        let!(:work_without_poster) { create(:work, poster: nil) }
        let!(:work_with_empty_poster) { create(:work, poster: '') }

        before do
          work_with_poster.poster_image.attach(
            io: StringIO.new('poster'), filename: 'poster.jpg', content_type: 'image/jpeg'
          )
          get '/api/v1/works', params: { with_poster: true }
        end

        it 'returns only works with a poster' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(work_with_poster.slug)
        end

        it 'does not return works without a poster' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).not_to include(work_without_poster.slug, work_with_empty_poster.slug)
        end
      end

      describe 'with_release_date' do
        let!(:work_with_date) { create(:work, release_date: '2024-01-01') }
        let!(:work_without_date) { create(:work, release_date: nil) }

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
        let!(:work_with_low_rating) { create(:work, global_rating: 2.0) }
        let!(:work_without_rating) { create(:work, global_rating: nil) }

        before { get '/api/v1/works', params: { with_top_rating: true } }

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

      describe 'with_synopsis' do
        let!(:work_with_synopsis) { create(:work, synopsis: 'A great synopsis') }
        let!(:work_without_synopsis) { create(:work, synopsis: nil) }
        let!(:work_with_empty_synopsis) { create(:work, synopsis: '') }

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
        let!(:recent_work) { create(:work, release_date: '2024-06-01') }
        let!(:newest_work) { create(:work, release_date: '2025-01-01') }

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

        it 'applies all filters together' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(matching_work.slug)
          expect(slugs).not_to include(wrong_type.slug, no_poster.slug, no_rating.slug)
        end
      end

      describe 'search' do
        let!(:work_by_title) { create(:work, title: 'The Dark Knight') }
        let!(:work_by_slug) { create(:work, title: 'Random Movie', slug: 'batman-begins') }
        let!(:work_by_synopsis) { create(:work, title: 'Another Movie', synopsis: 'A story about Batman saving Gotham') }
        let!(:work_by_alt_title) { create(:work, title: 'Third Movie', alternative_titles: ['Batman Returns', 'Le Retour de Batman']) }
        let!(:unrelated_work) { create(:work, title: 'Spider-Man', slug: 'spider-man', synopsis: 'A spider hero') }

        context 'when searching by title' do
          before { get '/api/v1/works', params: { search: 'Dark Knight' } }

          it 'returns works matching the title' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(work_by_title.slug)
            expect(slugs).not_to include(unrelated_work.slug)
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
          let!(:batman_movie) { create(:work, title: 'Batman Movie', work_type: 'movie') }
          let!(:batman_serie) { create(:work, title: 'Batman Serie', work_type: 'serie') }

          before { get '/api/v1/works', params: { search: 'Batman', work_type: 'movie' } }

          it 'applies both search and work_type filters' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).to include(batman_movie.slug)
          end

          it 'does not return works that do not match both filters' do
            slugs = json_response['works'].pluck('slug')
            expect(slugs).not_to include(batman_serie.slug)
          end
        end
      end

      describe 'status' do
        let!(:ongoing_work) { create(:work, status: 'ongoing') }
        let!(:finished_work) { create(:work, status: 'finished') }

        before { get '/api/v1/works', params: { status: 'ongoing' } }

        it 'returns only works with the requested status' do
          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(ongoing_work.slug)
          expect(slugs).not_to include(finished_work.slug)
        end
      end

      describe 'genres' do
        let!(:drama) { Genre.create!(name: 'Drama', slug: 'drama') }
        let!(:comedy) { Genre.create!(name: 'Comedy', slug: 'comedy') }
        let!(:drama_work) { create(:work, genres: [drama]) }
        let!(:comedy_work) { create(:work, genres: [comedy]) }

        it 'accepts a scalar genre and normalizes it to an array' do
          get '/api/v1/works', params: { genres: drama.slug }

          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(drama_work.slug)
          expect(slugs).not_to include(comedy_work.slug)
        end

        it 'accepts multiple genres' do
          get '/api/v1/works', params: { genres: [drama.slug, comedy.slug] }

          expect(json_response['works'].pluck('slug')).to include(drama_work.slug, comedy_work.slug)
        end
      end

      describe 'countries' do
        let!(:french_work) { create(:work, original_language: 'FR') }
        let!(:japanese_work) { create(:work, original_language: 'JP') }

        it 'accepts a scalar country and normalizes it to an array' do
          get '/api/v1/works', params: { countries: 'FR' }

          slugs = json_response['works'].pluck('slug')
          expect(slugs).to include(french_work.slug)
          expect(slugs).not_to include(japanese_work.slug)
        end

        it 'accepts multiple countries' do
          get '/api/v1/works', params: { countries: %w[FR JP] }

          expect(json_response['works'].pluck('slug')).to include(french_work.slug, japanese_work.slug)
        end
      end
    end

    describe 'sorting' do
      let!(:alpha) { create(:work, title: 'Alpha', global_rating: 2, release_date: '2020-01-01') }
      let!(:zulu) { create(:work, title: 'Zulu', global_rating: 5, release_date: '2025-01-01') }

      it 'sorts an allowed column ascending by default' do
        get '/api/v1/works', params: { sort_by: 'title' }

        expect(json_response['works'].pluck('title')).to eq(json_response['works'].pluck('title').sort)
      end

      it 'sorts an allowed column descending' do
        get '/api/v1/works', params: { sort_by: 'title', sort_order: 'desc' }

        expect(json_response['works'].pluck('title')).to eq(json_response['works'].pluck('title').sort.reverse)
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
    end
  end

  describe '#GET /api/v1/works/:id' do
    let!(:work) { create(:work) }

    it 'returns the work using its slug and the show view' do
      get "/api/v1/works/#{work.slug}"

      expect(response).to have_http_status(:ok)
      expect(json_response).to include('slug' => work.slug, 'seasons' => be_an(Array))
    end

    it 'returns not found for an unknown slug' do
      get '/api/v1/works/unknown'

      expect(response).to have_http_status(:not_found)
      expect(json_response['errors']).to eq(['not found'])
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
      it 'creates a manual work with permitted attributes and genres' do
        expect do
          post '/api/v1/works', params: {
            title: 'New Work', slug: 'new-work', work_type: 'movie', status: 'ongoing',
            alternative_titles: ['Alternate'], genre_ids: [existing_genre.id]
          }
        end.to change(Work, :count).by(1)

        work = Work.find_by!(slug: 'new-work')
        expect(response).to have_http_status(:created)
        expect(work).to have_attributes(source: 'manual', status: 'ongoing', alternative_titles: ['Alternate'])
        expect(work.genres).to contain_exactly(existing_genre)
        expect(json_response['slug']).to eq(work.slug)
      end

      it 'creates and assigns unique custom genres' do
        post '/api/v1/works', params: {
          title: 'Custom Genres', work_type: 'serie', custom_genres: 'Sci Fi, Sci Fi, Mystery'
        }

        expect(response).to have_http_status(:created)
        expect(Work.find_by!(title: 'Custom Genres').genres.pluck(:name)).to contain_exactly('Sci Fi', 'Mystery')
      end

      it 'returns validation errors for invalid attributes' do
        post '/api/v1/works', params: { title: '', work_type: 'movie' }

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response['errors']).to be_present
      end
    end

    describe '#PATCH /api/v1/works/:id' do
      let!(:work) { create(:work, title: 'Before') }

      it 'updates the work and replaces its genres' do
        other_genre = Genre.create!(name: 'Comedy', slug: 'comedy')
        work.genres = [existing_genre]

        patch "/api/v1/works/#{work.slug}", params: { title: 'After', genre_ids: [other_genre.id] }

        expect(response).to have_http_status(:ok)
        expect(work.reload.title).to eq('After')
        expect(work.genres).to contain_exactly(other_genre)
        expect(json_response['title']).to eq('After')
      end

      it 'keeps existing genres when no genre ids are supplied' do
        work.genres = [existing_genre]

        patch "/api/v1/works/#{work.slug}", params: { title: 'After' }

        expect(work.reload.genres).to contain_exactly(existing_genre)
      end

      it 'returns validation errors without updating invalid attributes' do
        patch "/api/v1/works/#{work.slug}", params: { title: '' }

        expect(response).to have_http_status(:unprocessable_content)
        expect(work.reload.title).to eq('Before')
        expect(json_response['errors']).to be_present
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

        expect(response).to have_http_status(:no_content)
      end

      it 'returns not found for an unknown slug' do
        delete '/api/v1/works/unknown'

        expect(response).to have_http_status(:not_found)
      end

      it 'returns validation errors when destruction fails' do
        allow_any_instance_of(Work).to receive(:destroy) do |record|
          record.errors.add(:base, 'Cannot delete work')
          false
        end

        delete "/api/v1/works/#{work.slug}"

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response['errors']).to include('Cannot delete work')
      end
    end
  end
end
