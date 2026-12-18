# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/works', type: :request do
  let(:signed_in_user) { nil }

  before do
    create(:work, work_type: 'movie', original_language: 'ja', global_rating: 7.5)
    sign_in(signed_in_user) if signed_in_user
  end

  path '/api/v1/works/languages' do
    get('original languages of the catalogue works') do
      tags 'Works'
      description 'Codes of the original languages of the main works, offered by the languages filter of the catalogue.'
      produces 'application/json'

      response(200, 'successful') do
        schema type: :array, items: { type: :string }

        run_test!
      end
    end
  end

  path '/api/v1/works/facets' do
    get('works counts for the catalogue filters') do
      tags 'Works'
      description 'Counts the works matching the filters, and for each filter option the works it would match ' \
                  '(each facet ignores its own filter). When nothing matches, suggests the filter to remove.'
      produces 'application/json'
      parameter name: :search, in: :query, type: :string, required: false
      parameter name: :work_type, in: :query, type: :string, required: false,
                enum: ['movie', 'serie', 'anime', 'manga', 'manhwa']
      parameter name: 'genres[]', in: :query, type: :array, items: { type: :string }, required: false
      parameter name: 'countries[]', in: :query, type: :array, items: { type: :string }, required: false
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
        let(:work_type) { 'movie' }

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
