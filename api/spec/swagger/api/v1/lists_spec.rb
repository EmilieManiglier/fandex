# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/lists', type: :request do
  let(:user) { create(:user) }
  let(:list) { create(:list, user: user) }
  let(:target) { create(:list, user: user) }
  let(:work) { create(:work) }
  let(:slug) { list.slug }
  let(:work_slug) { work.slug }

  before do
    sign_in(user)
    list.works << work
  end

  path '/api/v1/lists/{slug}/works/{work_slug}/move' do
    parameter name: :slug, in: :path, type: :string, description: 'Slug of the list holding the work'
    parameter name: :work_slug, in: :path, type: :string

    post('move a work to other lists of the current user') do
      tags 'Lists'
      description 'Adds the work to every given list and removes it from this one, all at once.'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :view, in: :query, type: :string, required: false, enum: ['with_work_slugs'],
                description: 'Returns the slugs of the list works instead of the works'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { list_slugs: { type: :array, items: { type: :string } } },
        required: ['list_slugs']
      }

      let(:body) { { list_slugs: [target.slug] } }

      response(200, 'successful') do
        let(:view) { 'with_work_slugs' }

        schema type: :object,
               properties: { slug: { type: :string }, works_count: { type: :integer },
                             work_slugs: { type: :array, items: { type: :string } } },
               required: ['slug', 'works_count', 'work_slugs']

        run_test!
      end

      response(422, 'a target list is not another list of the current user') do
        let(:body) { { list_slugs: [list.slug] } }

        run_test!
      end

      response(404, 'work not in the list') do
        let(:work_slug) { create(:work).slug }

        run_test!
      end
    end
  end

  path '/api/v1/lists/{slug}/works/{work_slug}/copy' do
    parameter name: :slug, in: :path, type: :string, description: 'Slug of the list holding the work'
    parameter name: :work_slug, in: :path, type: :string

    post('copy a work to other lists of the current user') do
      tags 'Lists'
      description 'Adds the work to every given list, all at once, and keeps it in this one. ' \
                  'A copy between "À voir" and "Vu" is refused: a work cannot be in both.'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :view, in: :query, type: :string, required: false, enum: ['with_work_slugs'],
                description: 'Returns the slugs of the list works instead of the works'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { list_slugs: { type: :array, items: { type: :string } } },
        required: ['list_slugs']
      }

      let(:body) { { list_slugs: [target.slug] } }

      response(200, 'successful') do
        let(:view) { 'with_work_slugs' }

        schema type: :object,
               properties: { slug: { type: :string }, works_count: { type: :integer },
                             work_slugs: { type: :array, items: { type: :string } } },
               required: ['slug', 'works_count', 'work_slugs']

        run_test!
      end

      response(422, 'a target list is not another list of the current user') do
        let(:body) { { list_slugs: [list.slug] } }

        run_test!
      end
    end
  end
end
