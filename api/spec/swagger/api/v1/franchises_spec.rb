# frozen_string_literal: true

require 'swagger_helper'

FRANCHISE_SCHEMA = {
  type: :object,
  properties: {
    id: { type: :integer },
    slug: { type: :string },
    name: { type: :string },
    description: { type: :string, nullable: true },
    poster: { type: :string, nullable: true },
    banner: { type: :string, nullable: true },
    works_count: { type: :integer }
  },
  required: ['id', 'slug', 'name', 'works_count']
}.freeze

FRANCHISE_DETAILS_SCHEMA = FRANCHISE_SCHEMA.deep_merge(
  properties: {
    external_ids: {
      type: :array,
      items: {
        type: :object,
        properties: { source: { type: :string, enum: ['tmdb', 'anilist'] }, external_id: { type: :integer } },
        required: ['source', 'external_id']
      }
    },
    works: {
      type: :array,
      items: {
        type: :object,
        properties: {
          id: { type: :integer },
          slug: { type: :string },
          title: { type: :string },
          work_type: { type: :string },
          poster: { type: :string, nullable: true },
          release_date: { type: :string, nullable: true },
          # Blueprinter renders blank fields as an empty string
          release_year: { oneOf: [{ type: :integer }, { type: :string }] },
          alternative_titles: { type: :array, items: { type: :string } }
        },
        required: ['id', 'slug', 'title', 'work_type']
      }
    }
  },
  required: ['id', 'slug', 'name', 'works_count', 'external_ids', 'works']
).freeze

RSpec.describe 'api/v1/franchises', type: :request do
  let(:admin) { create(:user, :admin) }
  let!(:franchise) { create(:franchise, name: 'Terre du Milieu') }

  before { sign_in(admin) }

  path '/api/v1/franchises' do
    get('list franchises') do
      tags 'Franchises'
      produces 'application/json'
      parameter name: :search, in: :query, type: :string, required: false, description: 'Searched name'
      parameter name: :page, in: :query, type: :integer, required: false
      parameter name: :limit, in: :query, type: :integer, required: false

      response(200, 'successful') do
        schema type: :object,
               properties: {
                 franchises: { type: :array, items: FRANCHISE_SCHEMA },
                 meta: { type: :object }
               },
               required: ['franchises', 'meta']

        run_test!
      end
    end

    post('create a franchise') do
      tags 'Franchises'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { name: { type: :string }, slug: { type: :string }, description: { type: :string } },
        required: ['name']
      }

      let(:body) { { name: 'Le Hobbit' } }

      response(201, 'created') do
        schema FRANCHISE_DETAILS_SCHEMA

        run_test!
      end

      response(401, 'not an admin') do
        let(:admin) { create(:user) }

        run_test!
      end
    end
  end

  path '/api/v1/franchises/{id}' do
    parameter name: :id, in: :path, type: :string, description: 'Franchise slug'

    let(:id) { franchise.slug }

    get('show a franchise with its main works') do
      tags 'Franchises'
      produces 'application/json'

      response(200, 'successful') do
        schema FRANCHISE_DETAILS_SCHEMA

        let(:id) { create(:work, franchise: franchise).franchise.slug }

        run_test!
      end

      response(404, 'not found') do
        let(:id) { 'unknown' }

        run_test!
      end
    end

    put('update a franchise') do
      tags 'Franchises'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { name: { type: :string }, slug: { type: :string }, description: { type: :string } }
      }

      let(:body) { { name: 'Terre du Milieu (saga)' } }

      response(200, 'successful') do
        schema FRANCHISE_DETAILS_SCHEMA

        run_test!
      end
    end

    delete('delete a franchise, its works are kept') do
      tags 'Franchises'

      response(204, 'no content') do
        run_test!
      end
    end
  end

  path '/api/v1/franchises/{id}/works' do
    parameter name: :id, in: :path, type: :string, description: 'Franchise slug'

    let(:id) { franchise.slug }

    post('link works to a franchise (seasons are ignored)') do
      tags 'Franchises'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { work_ids: { type: :array, items: { type: :integer } } },
        required: ['work_ids']
      }

      let(:body) { { work_ids: create_list(:work, 2).map(&:id) } }

      response(200, 'successful') do
        schema FRANCHISE_DETAILS_SCHEMA

        run_test!
      end

      response(401, 'not an admin') do
        let(:admin) { create(:user) }

        run_test!
      end
    end
  end

  path '/api/v1/franchises/{id}/works/{work_slug}' do
    parameter name: :id, in: :path, type: :string, description: 'Franchise slug'
    parameter name: :work_slug, in: :path, type: :string, description: 'Work slug'

    let(:id) { franchise.slug }
    let(:work_slug) { create(:work, franchise: franchise).slug }

    delete('unlink a work from a franchise') do
      tags 'Franchises'
      produces 'application/json'

      response(200, 'successful') do
        schema FRANCHISE_DETAILS_SCHEMA

        run_test!
      end

      response(404, 'work not in the franchise') do
        let(:work_slug) { create(:work).slug }

        run_test!
      end
    end
  end

  path '/api/v1/franchises/{id}/merge' do
    parameter name: :id, in: :path, type: :string, description: 'Slug of the franchise that is kept'

    let(:id) { franchise.slug }

    post('merge another franchise into this one: its works and external ids are moved, then it is deleted') do
      tags 'Franchises'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { source_slug: { type: :string, description: 'Slug of the franchise that is deleted' } },
        required: ['source_slug']
      }

      let(:body) { { source_slug: create(:franchise, name: 'Le Hobbit').slug } }

      response(200, 'successful') do
        schema FRANCHISE_DETAILS_SCHEMA

        run_test!
      end

      response(422, 'merge with itself') do
        let(:body) { { source_slug: franchise.slug } }

        run_test!
      end

      response(404, 'unknown source franchise') do
        let(:body) { { source_slug: 'unknown' } }

        run_test!
      end
    end
  end
end
