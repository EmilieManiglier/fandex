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
        let!(:work_with_poster) { create(:work, poster: 'https://example.com/poster.jpg') }
        let!(:work_without_poster) { create(:work, poster: nil) }
        let!(:work_with_empty_poster) { create(:work, poster: '') }

        before { get '/api/v1/works', params: { with_poster: true } }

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
        let!(:matching_work) { create(:work, work_type: 'movie', poster: 'https://example.com/poster.jpg', global_rating: 4.0) }
        let!(:wrong_type) { create(:work, work_type: 'serie', poster: 'https://example.com/poster.jpg', global_rating: 3.0) }
        let!(:no_poster) { create(:work, work_type: 'movie', poster: nil, global_rating: 7.0) }
        let!(:no_rating) { create(:work, work_type: 'movie', poster: 'https://example.com/poster.jpg', global_rating: nil) }

        before { get '/api/v1/works', params: { work_type: 'movie', with_poster: true, with_top_rating: true } }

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
    end
  end
end
