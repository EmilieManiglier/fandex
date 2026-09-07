# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkRating do
  describe 'validations' do
    it 'allows one rating per user and work' do
      rating = create(:work_rating)
      duplicate = build(:work_rating, user: rating.user, work: rating.work)

      expect(duplicate).not_to be_valid
    end

    it 'requires a score between above 0' do
      expect(build(:work_rating, score: -0.5)).not_to be_valid
    end

    it 'requires a score below 10' do
      expect(build(:work_rating, score: 10.5)).not_to be_valid
    end
  end

  describe 'global rating recalculation' do
    it 'averages the TMDB rating and user ratings' do
      work = create(:work, tmdb_rating: 8.0)

      create(:work_rating, work: work, score: 10.0)
      create(:work_rating, work: work, score: 4.0)

      expect(work.reload.global_rating).to eq(7.3)
    end

    it 'uses the user rating when there is no TMDB rating' do
      work = create(:work, tmdb_rating: nil, global_rating: nil)

      create(:work_rating, work: work, score: 7.0)

      expect(work.reload.global_rating).to eq(7.0)
    end

    it 'falls back to the TMDB rating when the last user rating is deleted' do
      work = create(:work, tmdb_rating: 8.0)
      rating = create(:work_rating, work: work, score: 6.0)

      rating.destroy!

      expect(work.reload.global_rating).to eq(8.0)
    end
  end
end
