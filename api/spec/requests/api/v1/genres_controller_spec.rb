# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::GenresController do
  let!(:zombie) { Genre.create!(name: 'Zombie', slug: 'zombie') }
  let!(:adventure) { Genre.create!(name: 'Adventure', slug: 'adventure') }

  describe '#GET /api/v1/genres' do
    context 'when unauthenticated' do
      before { get '/api/v1/genres' }

      it_behaves_like 'successful status'

      it_behaves_like 'json content type'

      it 'returns genres ordered by name with the default view' do
        expect(json_response).to eq([
                                      { 'name' => adventure.name, 'slug' => adventure.slug },
                                      { 'name' => zombie.name, 'slug' => zombie.slug }
                                    ])
      end
    end

    context 'when authenticated as a regular user' do
      include_context 'with authenticated user'

      before { get '/api/v1/genres' }

      it 'includes the default fields' do
        expect(json_response).to all(include('name', 'slug'))
      end

      it 'does not include the admin field' do
        expect(json_response).to all(satisfy { |genre| genre.exclude?('id') })
      end
    end

    context 'when authenticated as an admin' do
      include_context 'with authenticated admin'

      before { get '/api/v1/genres' }

      it 'uses the admin view' do
        expect(json_response).to eq([
                                      { 'id' => adventure.id, 'name' => adventure.name, 'slug' => adventure.slug },
                                      { 'id' => zombie.id, 'name' => zombie.name, 'slug' => zombie.slug }
                                    ])
      end
    end
  end
end
