# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MainWorkActionsTransfer do
  let(:user) { create(:user) }
  let(:main_work) { create(:work, work_type: 'serie') }
  let!(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 10) }

  # Ratings and progressions given to the main work before it had seasons
  def insert_on_main_work(record)
    record.save!(validate: false)
  end

  context 'when the season was already rated' do
    before do
      create(:work_rating, user: user, work: season, score: 9.0)
      insert_on_main_work(build(:work_rating, user: user, work: main_work, score: 6.0))
      described_class.call(season)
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
      described_class.call(season)
    end

    it 'keeps the season progression' do
      expect(season.work_progresses.find_by(user: user).current_unit).to eq(8)
    end

    it 'removes the progression of the main work' do
      expect(main_work.work_progresses).to be_empty
    end
  end
end
