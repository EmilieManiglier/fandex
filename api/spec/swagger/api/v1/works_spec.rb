# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/works', type: :request do
  let(:signed_in_user) { nil }

  before do
    create(:work, work_type: 'movie', original_language: 'ja', global_rating: 7.5, keywords: ['music'])
    sign_in(signed_in_user) if signed_in_user
  end

  path '/api/v1/works' do
    get('list the catalogue works, or the works of a list of the current user') do
      tags 'Works'
      description 'For a signed in user, next_season gives the next season to follow of the main works ' \
                  'they started (a season in progress, or the first one not watched), and to_watch / watched ' \
                  'tell whether the work (or the main work of a season) is in their "À voir" / "Vu" list. ' \
                  'Signed out visitors get a response cached until a work changes (1 hour at most), except for a ' \
                  'free text search.'
      produces 'application/json'
      parameter name: :list, in: :query, type: :string, required: false, description: 'Slug of a list'

      let(:signed_in_user) { create(:user) }

      response(200, 'successful') do
        let!(:season_progress) do
          season = create(:work, work_type: 'serie', parent_work: create(:work, work_type: 'serie'),
                                 season_number: 1, episode_count: 5)
          create(:work_progress, user: signed_in_user, work: season, current_unit: 2)
        end

        schema type: :object,
               properties: {
                 works: {
                   type: :array,
                   items: {
                     type: :object,
                     properties: {
                       slug: { type: :string },
                       next_season: {
                         type: :object,
                         nullable: true,
                         properties: {
                           season_number: { type: :integer },
                           slug: { type: :string },
                           status: { type: :string, enum: ['to_watch', 'watching'] }
                         },
                         required: ['season_number', 'slug', 'status']
                       },
                       to_watch: { type: :boolean, nullable: true, description: 'Null when signed out' },
                       watched: { type: :boolean, nullable: true, description: 'Null when signed out' }
                     },
                     required: ['slug', 'next_season', 'to_watch', 'watched']
                   }
                 },
                 meta: { type: :object }
               },
               required: ['works', 'meta']

        run_test! do
          expect(json_response['works'].pluck('next_season').compact.first['slug']).to eq(season_progress.work.slug)
        end
      end
    end
  end

  path '/api/v1/works/languages' do
    get('original languages of the catalogue works') do
      tags 'Works'
      description 'Codes of the original languages of the main works, offered by the languages filter of the ' \
                  'catalogue. Signed out visitors get a response cached until a work changes (1 hour at most).'
      produces 'application/json'

      response(200, 'successful') do
        schema type: :array, items: { type: :string }

        run_test!
      end
    end
  end

  path '/api/v1/works/keywords' do
    get('keywords offered by the catalogue keywords filter') do
      tags 'Works'
      description 'The most used keywords containing the term, among the works matching the other filters ' \
                  '(the keywords filter is ignored), with the selected keywords first. ' \
                  'Signed out visitors get a response cached until a work changes (1 hour at most), except for a ' \
                  'free text search.'
      produces 'application/json'
      parameter name: :term, in: :query, type: :string, required: false
      parameter name: 'keywords[]', in: :query, type: :array, items: { type: :string }, required: false,
                description: 'Selected keywords, returned even when they do not contain the term'
      parameter name: :search, in: :query, type: :string, required: false
      parameter name: 'work_type[]', in: :query, type: :array, required: false,
                items: { type: :string, enum: ['movie', 'serie', 'anime', 'manga', 'manhwa'] }
      parameter name: :list, in: :query, type: :string, required: false,
                description: 'Slug of a list of the signed in user: keywords of the works of that list only'

      response(200, 'successful') do
        let(:term) { 'mus' }

        schema type: :array,
               items: {
                 type: :object,
                 properties: {
                   value: { type: :string, description: 'Lowercased keyword, sent back in keywords[]' },
                   label: { type: :string },
                   count: { type: :integer }
                 },
                 required: ['value', 'label', 'count']
               }

        run_test! do
          expect(json_response.pluck('value')).to eq(['music'])
        end
      end

      response(401, 'list requested while signed out') do
        let(:list) { 'to-watch' }

        run_test!
      end
    end
  end

  path '/api/v1/works/facets' do
    get('works counts for the catalogue filters') do
      tags 'Works'
      description 'Counts the works matching the filters, and for each filter option the works it would match ' \
                  '(each facet ignores its own filter). When nothing matches, suggests the filter to remove. ' \
                  'Signed out visitors get a response cached until a work changes (1 hour at most), except for a ' \
                  'free text search.'
      produces 'application/json'
      parameter name: :search, in: :query, type: :string, required: false
      parameter name: 'work_type[]', in: :query, type: :array, required: false,
                items: { type: :string, enum: ['movie', 'serie', 'anime', 'manga', 'manhwa'] },
                description: 'Works of any of these types'
      parameter name: 'genres[]', in: :query, type: :array, items: { type: :string }, required: false
      parameter name: 'countries[]', in: :query, type: :array, items: { type: :string }, required: false
      parameter name: 'keywords[]', in: :query, type: :array, items: { type: :string }, required: false,
                description: 'Works having any of these keywords, whatever their case'
      parameter name: :status, in: :query, type: :string, required: false,
                enum: ['finished', 'ongoing', 'cancelled', 'upcoming']
      parameter name: :min_rating, in: :query, type: :number, required: false
      parameter name: :year_from, in: :query, type: :integer, required: false
      parameter name: :year_to, in: :query, type: :integer, required: false
      parameter name: :hide_listed, in: :query, type: :boolean, required: false,
                description: 'Hides the works in the lists of the signed in user'
      parameter name: :all_content, in: :query, type: :boolean, required: false,
                description: 'Admin only: ignores the content hidden by the signed in user'
      parameter name: :list, in: :query, type: :string, required: false,
                description: 'Slug of a list of the signed in user: counts the works of that list only'

      response(200, 'successful') do
        let(:'work_type[]') { ['movie', 'serie'] } # rubocop:disable RSpec/VariableName

        schema type: :object,
               properties: {
                 total: { type: :integer },
                 work_types: { type: :object, additionalProperties: { type: :integer } },
                 genres: { type: :object, additionalProperties: { type: :integer } },
                 countries: { type: :object, additionalProperties: { type: :integer } },
                 status: { type: :object, additionalProperties: { type: :integer } },
                 min_rating: { type: :object, additionalProperties: { type: :integer } },
                 blocking_filter: {
                   type: :object,
                   nullable: true,
                   properties: { filter: { type: :string }, count: { type: :integer } }
                 }
               },
               required: ['total', 'work_types', 'genres', 'countries', 'status', 'min_rating', 'blocking_filter']

        run_test!
      end

      response(401, 'list requested while signed out') do
        let(:list) { 'to-watch' }

        run_test!
      end

      response(404, 'list not found') do
        let(:list) { 'unknown-list' }
        let(:signed_in_user) { create(:user) }

        run_test!
      end
    end
  end
end
