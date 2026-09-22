# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Tmdb::Mapper do
  describe '.tv_to_work' do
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
end
