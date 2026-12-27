# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UserDataExport do
  subject(:export) { described_class.call(user: user) }

  let(:user) { create(:user, firstname: 'Jane') }
  let(:work) { create(:work, title: 'Dune') }
  let(:season) { Season.create!(work: create(:work, work_type: 'serie', title: 'Arcane'), number: 2) }

  it 'exports the account' do
    expect(export['account']).to include('email' => user.email, 'username' => user.username, 'firstname' => 'Jane')
  end

  it 'does not export the secrets of the account' do
    expect(export['account'].keys).not_to include('encrypted_password', 'confirmation_code_digest',
                                                  'reset_password_token')
  end

  it 'exports the data under keys meant for the user' do
    expect(export['lists'].first.keys).to include('public', 'default_list')
  end

  it 'does not export internal identifiers' do
    expect(export.to_json).not_to match(/"(id|\w+_id)":/)
  end

  it 'exports the accepted terms' do
    expect(export['terms_acceptances'].pluck('version')).to eq(user.terms.pluck(:version))
  end

  it 'exports the works of the lists' do
    create(:list_work, list: user.favorites_list, work: work)
    favorites = export['lists'].find { it['slug'] == List::FAVORITES_SLUG }
    expect(favorites['works'].pluck('work')).to eq([{ 'title' => 'Dune', 'work_type' => 'movie', 'slug' => work.slug }])
  end

  it 'exports the seasons of the lists' do
    list = create(:list, user: user)
    UserSeasonEntry.create!(user: user, list: list, season: season, status: 'watching')
    exported_list = export['lists'].find { it['slug'] == list.slug }
    expect(exported_list['seasons'].first).to include('status' => 'watching',
                                                      'season' => hash_including('number' => 2))
  end

  it 'exports the work ratings' do
    create(:work_rating, user: user, work: work, score: 8)
    expect(export['work_ratings'].first).to include('score' => 8.0, 'work' => hash_including('title' => 'Dune'))
  end

  it 'exports the season ratings' do
    Rating.create!(user: user, season: season, score: 6)
    expect(export['season_ratings'].first).to include('score' => 6.0)
  end

  it 'exports the progresses' do
    create(:work_progress, user: user, current_unit: 3)
    expect(export['progresses'].first['episodes_or_chapters_reached']).to eq(3)
  end

  it 'exports the watch counts' do
    create(:work_watch_count, user: user, work: work, count: 3)
    expect(export['watch_counts'].first).to include('times_watched' => 3, 'work' => hash_including('title' => 'Dune'))
  end

  it 'exports the watch dates' do
    create(:work_watch_date, user: user, work: work, year: 2021, month: 5)
    expect(export['watch_dates'].first).to include('year' => 2021, 'month' => 5, 'day' => nil)
  end

  it 'exports the comments' do
    create(:comment, user: user, work: work, content: 'Un chef-d’œuvre')
    expect(export['comments'].first).to include('content' => 'Un chef-d’œuvre', 'visibility' => 'private')
  end

  it 'exports whether the comments contain spoilers' do
    create(:comment, user: user, work: work, spoiler: true)
    expect(export['comments'].first['spoiler']).to be(true)
  end

  it 'exports the comment reports with the work of the reported comment' do
    create(:comment_report, user: user, comment: create(:comment, :published, work: work), reason: 'spam')
    expect(export['comment_reports'].first).to include('reason' => 'spam', 'work' => hash_including('title' => 'Dune'))
  end

  it 'does not export the content of the reported comment, written by another user' do
    create(:comment_report, user: user, comment: create(:comment, :published, content: 'Not mine'))
    expect(export['comment_reports'].to_json).not_to include('Not mine')
  end

  it 'exports the release notifications' do
    create(:notification, user: user, work: work, released_on: Date.new(2026, 12, 21))
    expect(export['release_notifications'].first)
      .to include('released_on' => '2026-12-21', 'work' => include('title' => 'Dune'))
  end

  it 'exports the release alerts' do
    create(:release_alert, user: user, work: create(:work, title: 'Avatar 4', release_date: 1.year.from_now))
    expect(export['release_alerts'].first['work']).to include('title' => 'Avatar 4')
  end

  it 'does not export the data of other users' do
    create(:comment, work: work)
    expect(export['comments']).to be_empty
  end

  describe 'classification of the columns' do
    described_class::EXPORTED_COLUMNS.each do |model, exported_columns|
      it "exports or excludes on purpose every column of #{model.table_name}" do
        classified_columns = exported_columns.keys + described_class::EXCLUDED_COLUMNS.fetch(model)
        expect(model.column_names).to match_array(classified_columns)
      end
    end

    it 'exports every table holding data of a user' do
      Rails.application.eager_load!
      user_tables = ApplicationRecord.descendants.select { it.table_exists? && it.column_names.include?('user_id') }
      expect(described_class::EXPORTED_COLUMNS.keys).to include(*user_tables)
    end
  end
end
