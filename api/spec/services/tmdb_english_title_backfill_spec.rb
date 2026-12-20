# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbEnglishTitleBackfill do
  subject(:renamed_count) { backfill.call }

  let(:backfill) { described_class.new }
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let!(:show) do
    create(:work, title: '카드왕 믹스마스터', slug: nil, work_type: 'serie', source: 'tmdb', tmdb_id: 42,
                  alternative_titles: [])
  end
  let!(:season) { create(:work, title: '카드왕 믹스마스터 - Saison 1', slug: nil, parent_work: show, season_number: 1) }

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:english_title).with(:tv, 42).and_return('Mix Master')
    allow(backfill).to receive(:sleep)
  end

  it 'counts the renamed works' do
    expect(renamed_count).to eq(1)
  end

  it 'gives its English title to the work' do
    renamed_count
    expect(show.reload.title).to eq('Mix Master')
  end

  it 'keeps the original title as alternative title' do
    renamed_count
    expect(show.reload.alternative_titles).to eq(['카드왕 믹스마스터'])
  end

  it 'generates the slug of the work again' do
    renamed_count
    expect(show.reload.slug).to eq('mix-master')
  end

  it 'renames the seasons of the work' do
    renamed_count
    expect(season.reload.title).to eq('Mix Master - Saison 1')
  end

  it 'generates the slugs of the seasons again' do
    renamed_count
    expect(season.reload.slug).to eq('mix-master-saison-1')
  end

  it 'does not request the works with a readable title' do
    create(:work, title: 'Parasite', source: 'tmdb', tmdb_id: 496_243)
    renamed_count
    expect(client).not_to have_received(:english_title).with(:movie, 496_243)
  end

  it 'keeps the title when TMDB has no English title either' do
    allow(client).to receive(:english_title).with(:tv, 42).and_return('카드왕 믹스마스터')
    renamed_count
    expect(show.reload.title).to eq('카드왕 믹스마스터')
  end

  it 'keeps the title when TMDB fails to return the English one' do
    allow(client).to receive(:english_title).and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit exceeded')
    renamed_count
    expect(show.reload.title).to eq('카드왕 믹스마스터')
  end
end
