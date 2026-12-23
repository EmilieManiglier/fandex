# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/people', type: :request do
  before do
    create(:work, cast_members: [{ 'id' => 6384, 'name' => 'Keanu Reeves', 'character' => 'Neo', 'photo' => nil }])
  end

  path '/api/v1/people/{id}' do
    parameter name: 'id', in: :path, type: :integer, description: 'TMDB person id'

    get('show an actor and the works of the catalogue they played in') do
      tags 'People'
      produces 'application/json'

      response(200, 'successful') do
        let(:id) { 6384 }

        schema type: :object,
               properties: {
                 id: { type: :integer },
                 name: { type: :string },
                 photo: { type: :string, nullable: true },
                 works: {
                   type: :array,
                   items: {
                     type: :object,
                     properties: {
                       slug: { type: :string },
                       title: { type: :string },
                       work_type: { type: :string },
                       character: { type: :string, nullable: true }
                     },
                     required: ['slug', 'title', 'work_type', 'character']
                   }
                 }
               },
               required: ['id', 'name', 'photo', 'works']

        run_test!
      end

      response(404, 'not found') do
        let(:id) { 1 }

        run_test!
      end
    end
  end
end
