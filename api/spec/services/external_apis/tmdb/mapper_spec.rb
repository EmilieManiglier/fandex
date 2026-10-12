# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Tmdb::Mapper do
  describe '.tv_to_work' do
    it 'marks a show with a future first air date as upcoming' do
      attributes = described_class.tv_to_work(
        {
          'name' => 'Future show',
          'status' => 'Ended',
          'first_air_date' => (Date.current + 1.day).to_s
        }
      )

      expect(attributes[:status]).to eq('upcoming')
    end

    it 'uses the readable localized title when the original title is not latin' do
      attributes = described_class.tv_to_work(
        {
          'id' => 305_227,
          'name' => 'Brothers in Arms',
          'original_name' => '豊臣兄弟！',
          'first_air_date' => '2026-01-04',
          'genre_ids' => [18],
          'origin_country' => ['JP'],
          'vote_average' => 8.6
        }
      )

      expect(attributes[:title]).to eq('Brothers in Arms')
      expect(attributes[:alternative_titles]).to eq(['豊臣兄弟！'])
    end
  end

  describe '.movie_to_work' do
    it 'marks a movie with a future release date as upcoming' do
      attributes = described_class.movie_to_work(
        'title' => 'Future movie',
        'status' => 'Released',
        'release_date' => (Date.current + 1.day).to_s
      )

      expect(attributes[:status]).to eq('upcoming')
    end
  end
end
