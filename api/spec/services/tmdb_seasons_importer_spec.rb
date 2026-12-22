# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbSeasonsImporter do
  subject(:import) { described_class.call(work: main_work, tv_details: tv_details, include_specials: include_specials) }

  let!(:main_work) { create(:work, work_type: 'serie', tmdb_id: 42) }
  let(:include_specials) { false }
  let(:tv_details) do
    { 'seasons' => [0, 1, 2].map { |number| { 'season_number' => number, 'air_date' => "202#{number}-05-01" } } }
  end

  it 'creates the seasons' do
    import
    expect(main_work.seasons.pluck(:season_number)).to contain_exactly(1, 2)
  end

  it 'updates the existing seasons' do
    create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, release_date: nil)
    import
    expect(main_work.seasons.find_by(season_number: 2).release_date).to eq(Date.new(2022, 5, 1))
  end

  it 'does not save the seasons TMDB left unchanged' do
    import
    season = main_work.seasons.find_by(season_number: 2)
    expect { described_class.call(work: main_work, tv_details: tv_details) }.not_to(change { season.reload.updated_at })
  end

  context 'with the specials' do
    let(:include_specials) { true }

    it 'creates the specials too' do
      import
      expect(main_work.seasons.pluck(:season_number)).to contain_exactly(0, 1, 2)
    end
  end

  context 'with a main work tracked before its first seasons' do
    let(:user) { create(:user) }

    before { create(:work_progress, user: user, work: main_work, current_unit: 3) }

    it 'moves the progression to the first season' do
      import
      expect(main_work.seasons.find_by(season_number: 1).work_progresses.find_by(user: user)).to be_present
    end
  end

  context 'without seasons' do
    let(:tv_details) { {} }

    it 'creates nothing' do
      expect { import }.not_to change(Work, :count)
    end
  end
end
