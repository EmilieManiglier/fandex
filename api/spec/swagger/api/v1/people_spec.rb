# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/people', type: :request do
  before do
    create(:work, cast_members: [{ 'id' => 6384, 'name' => 'Keanu Reeves', 'character' => 'Neo', 'photo' => nil }])
  end

  path '/api/v1/people/{id}' do
    parameter name: 'page', in: :query, type: :integer, required: false
    parameter name: 'limit', in: :query, type: :integer, required: false, description: 'Works per page, 100 at most'
    parameter name: 'id', in: :path, type: :string,
              description: 'Slug of the name (keanu-reeves), or TMDB person id for a name without slug'

    get('show an actor and the works of the catalogue they played in') do
      tags 'People'
      description 'Signed out visitors get a response cached until a work changes (1 hour at most).'
      produces 'application/json'

      response(200, 'successful') do
        let(:id) { 'keanu-reeves' }

        schema type: :object,
               properties: {
                 id: { type: :integer },
                 slug: { type: :string, nullable: true },
                 name: { type: :string },
                 photo: { type: :string, nullable: true },
                 meta: {
                   type: :object,
                   properties: { page: { type: :integer }, limit: { type: :integer }, count: { type: :integer } }
                 },
                 works: {
                   type: :array,
                   items: {
                     type: :object,
                     properties: {
                       slug: { type: :string },
                       title: { type: :string },
                       work_type: { type: :string },
                       character: { type: :string, nullable: true },
                       to_watch: { type: :boolean, nullable: true, description: 'Null when signed out' },
                       watched: { type: :boolean, nullable: true, description: 'Null when signed out' }
                     },
                     required: ['slug', 'title', 'work_type', 'character', 'to_watch', 'watched']
                   }
                 }
               },
               required: ['id', 'slug', 'name', 'photo', 'works', 'meta']

        run_test!
      end

      response(404, 'not found') do
        let(:id) { 1 }

        run_test!
      end
    end
  end
end
