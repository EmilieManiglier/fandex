# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MainWorkActionsTransfer do
  let(:user) { create(:user) }
  let(:main_work) { create(:work, work_type: 'serie', tmdb_rating: nil) }
  let!(:season) do
    create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 10, tmdb_rating: nil)
  end

  # Ratings and progressions given to the main work before it had seasons
  def insert_on_main_work(record)
    record.save!(validate: false)
  end

  def progress_of(work)
    work.work_progresses.find_by(user: user)&.current_unit
  end

  context 'when the main work was rated' do
    before do
      insert_on_main_work(build(:work_rating, user: user, work: main_work, score: 6.0))
      described_class.call(main_work)
    end

    it 'moves the rating to the first season' do
      expect(season.work_ratings.find_by(user: user).score).to eq(6.0)
    end

    it 'recalculates the global rating of the main work' do
      expect(main_work.reload.global_rating).to eq(6.0)
    end
  end

  context 'when the season was already rated' do
    before do
      create(:work_rating, user: user, work: season, score: 9.0)
      insert_on_main_work(build(:work_rating, user: user, work: main_work, score: 6.0))
      described_class.call(main_work)
    end

    it 'keeps the season rating' do
      expect(season.work_ratings.find_by(user: user).score).to eq(9.0)
    end

    it 'removes the rating of the main work' do
      expect(main_work.work_ratings).to be_empty
    end
  end

  context 'when the season was already tracked' do
    before do
      create(:work_progress, user: user, work: season, current_unit: 8)
      insert_on_main_work(build(:work_progress, user: user, work: main_work, current_unit: 2))
      described_class.call(main_work)
    end

    it 'keeps the season progression' do
      expect(progress_of(season)).to eq(8)
    end

    it 'removes the progression of the main work' do
      expect(main_work.work_progresses).to be_empty
    end
  end

  context 'when the main work has several seasons' do
    let!(:second_season) do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, episode_count: 0)
    end

    before do
      insert_on_main_work(build(:work_progress, user: user, work: main_work, current_unit: 14))
      described_class.call(main_work)
    end

    it 'fills the first season' do
      expect(progress_of(season)).to eq(10)
    end

    it 'gives what is left to a season not aired yet' do
      expect(progress_of(second_season)).to eq(4)
    end
  end

  context 'when the progression exceeds every season' do
    before do
      insert_on_main_work(build(:work_progress, user: user, work: main_work, current_unit: 25))
      described_class.call(main_work)
    end

    it 'caps it to the season total' do
      expect(progress_of(season)).to eq(10)
    end
  end
end
