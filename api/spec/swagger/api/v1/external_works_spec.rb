# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/external_works', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:result) do
    {
      title: 'Solo Leveling', alternative_titles: ['Na Honjaman Level Up'], synopsis: 'The Gate appeared.',
      poster: 'https://s4.anilist.co/cover.jpg', banner: 'https://s4.anilist.co/banner.jpg', work_type: 'manhwa',
      status: 'finished', release_date: '2018-03-04', release_year: 2018, original_language: 'ko', chapter_count: 201,
      anilist_id: 105_398, anilist_rating: 8.4, source: 'anilist', genre_ids: [], custom_genres: ['Action'],
      existing_work_slug: nil, excluded: false
    }
  end

  before do
    sign_in(admin)
    allow(ExternalWorkSearch).to receive(:call).and_return([result])
    allow(ExternalWorkSearch).to receive(:call).with(query: 'unavailable', work_type: 'manhwa')
                                               .and_raise(ExternalWorkSearch::SearchError)
  end

  path '/api/v1/external_works' do
    get('search a work on the external APIs (TMDB, AniList) to prefill the admin form') do
      tags 'External works'
      produces 'application/json'
      parameter name: :query, in: :query, type: :string, required: true, description: 'Searched title (2+ characters)'
      parameter name: :work_type, in: :query, required: true,
                schema: { type: :string, enum: ExternalWorkSearch::WORK_TYPES },
                description: 'TMDB for movie, serie and anime, AniList for manga and manhwa'

      let(:query) { 'solo leveling' }
      let(:work_type) { 'manhwa' }

      response(200, 'successful') do
        schema type: :object,
               properties: {
                 results: {
                   type: :array,
                   items: {
                     type: :object,
                     properties: {
                       title: { type: :string },
                       alternative_titles: { type: :array, items: { type: :string } },
                       synopsis: { type: :string, nullable: true },
                       poster: { type: :string, nullable: true },
                       banner: { type: :string, nullable: true },
                       work_type: { type: :string },
                       status: { type: :string },
                       release_date: { type: :string, nullable: true },
                       release_year: { type: :integer, nullable: true },
                       original_language: { type: :string, nullable: true },
                       chapter_count: { type: :integer, nullable: true },
                       tmdb_id: { type: :integer, nullable: true },
                       tmdb_rating: { type: :number, nullable: true },
                       anilist_id: { type: :integer, nullable: true },
                       anilist_rating: { type: :number, nullable: true },
                       source: { type: :string, enum: ['tmdb', 'anilist'] },
                       genre_ids: { type: :array, items: { type: :integer } },
                       custom_genres: { type: :array, items: { type: :string } },
                       existing_work_slug: { type: :string, nullable: true },
                       excluded: { type: :boolean }
                     },
                     required: ['title', 'work_type', 'source', 'genre_ids', 'custom_genres']
                   }
                 }
               },
               required: ['results']

        after do |example|
          example.metadata[:response][:content] = {
            'application/json' => { example: JSON.parse(response.body, symbolize_names: true) }
          }
        end

        run_test!
      end

      response(422, 'invalid work type') do
        let(:work_type) { 'book' }

        run_test!
      end

      response(401, 'not an admin') do
        let(:admin) { create(:user) }

        run_test!
      end

      response(502, 'external API unavailable') do
        let(:query) { 'unavailable' }

        run_test!
      end
    end
  end
end
