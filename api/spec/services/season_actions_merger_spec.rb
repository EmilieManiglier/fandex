# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SeasonActionsMerger do
  let(:user) { create(:user) }
  let(:main_work) { create(:work, work_type: 'serie', tmdb_rating: nil) }
  let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, tmdb_rating: nil) }

  def default_list(slug)
    user.lists.find_by!(slug: slug)
  end

  # Seasons could be added to lists and main works with seasons rated before the validations existed
  def insert_without_validation(record)
    record.save!(validate: false)
  end

  describe 'list entries' do
    let(:list) { create(:list, user: user) }

    context 'when a season of a main work with several seasons is in a custom list' do
      before do
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
        insert_without_validation(build(:list_work, list: list, work: season))
        described_class.call
      end

      it 'keeps the season' do
        expect(list.reload.works).to contain_exactly(season)
      end
    end

    context 'when the only season of a main work is in a list' do
      before do
        insert_without_validation(build(:list_work, list: list, work: season))
        described_class.call
      end

      it 'replaces the season by its main work' do
        expect(list.reload.works).to contain_exactly(main_work)
      end
    end

    context 'when the main work is already in the list' do
      before do
        list.works << main_work
        insert_without_validation(build(:list_work, list: list, work: season))
        described_class.call
      end

      it 'keeps a single entry' do
        expect(list.reload.list_works_count).to eq(1)
      end
    end

    context 'when the season is in "Vu" and the main work in "À voir"' do
      before do
        default_list(List::TO_WATCH_SLUG).works << main_work
        insert_without_validation(build(:list_work, list: default_list(List::WATCHED_SLUG), work: season))
        described_class.call
      end

      it 'keeps the main work in "À voir"' do
        expect(default_list(List::TO_WATCH_SLUG).works).to contain_exactly(main_work)
      end

      it 'removes the season from "Vu"' do
        expect(default_list(List::WATCHED_SLUG).works).to be_empty
      end
    end
  end

  describe 'ratings and progressions' do
    def insert_main_work_rating(score)
      insert_without_validation(build(:work_rating, user: user, work: main_work, score: score))
    end

    context 'when the main work has a single season' do
      before do
        season
        insert_main_work_rating(6.0)
        described_class.call
      end

      it 'moves the rating to the season' do
        expect(user.work_ratings.find_by(work: season).score).to eq(6.0)
      end

      it 'removes the rating of the main work' do
        expect(user.work_ratings.find_by(work: main_work)).to be_nil
      end

      it 'keeps the global rating of the main work' do
        expect(main_work.reload.global_rating).to eq(6.0)
      end
    end

    context 'when the main work with a single season has a progression' do
      before do
        season
        insert_without_validation(build(:work_progress, user: user, work: main_work, current_unit: 3))
        described_class.call
      end

      it 'moves the progression to the season' do
        expect(user.work_progresses.find_by(work: season).current_unit).to eq(3)
      end
    end

    context 'when the main work has several seasons' do
      before do
        season
        create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
        insert_main_work_rating(6.0)
        described_class.call
      end

      it 'keeps the rating of the main work' do
        expect(user.work_ratings.find_by(work: main_work).score).to eq(6.0)
      end
    end
  end
end
