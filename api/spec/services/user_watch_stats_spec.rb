# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UserWatchStats do
  subject(:stats) { described_class.call(user: user) }

  let(:user) { create(:user) }
  let(:watched_list) { user.lists.find_by!(slug: List::WATCHED_SLUG) }

  def mark_watched(work, watch_count: 1)
    create(:list_work, list: watched_list, work: work)
    create(:work_watch_count, user: user, work: work, count: watch_count) if watch_count > 1
  end

  def create_season(main_work, number, **attributes)
    create(:work, work_type: main_work.work_type, parent_work: main_work, season_number: number, **attributes)
  end

  context 'without any watched work' do
    it 'returns no time' do
      expect(stats[:total_minutes]).to eq(0)
    end
  end

  context 'with a watched movie' do
    before { mark_watched(create(:work, work_type: 'movie', runtime: 120)) }

    it 'counts its runtime' do
      expect(stats[:by_type]['movie']).to include(minutes: 120, estimated_minutes: 0, units_count: 1, works_count: 1)
    end
  end

  context 'with a movie watched three times' do
    before { mark_watched(create(:work, work_type: 'movie', runtime: 100), watch_count: 3) }

    it 'counts its runtime once per viewing' do
      expect(stats[:by_type]['movie'][:minutes]).to eq(300)
    end

    it 'returns the time of the rewatches apart' do
      expect(stats[:rewatch_minutes]).to eq(200)
    end

    it 'counts the movie once in the units' do
      expect(stats[:by_type]['movie'][:units_count]).to eq(1)
    end
  end

  context 'with a series without runtime watched twice' do
    let(:serie) { create(:work, work_type: 'serie') }

    before do
      create_season(serie, 1, episode_count: 10)
      mark_watched(serie, watch_count: 2)
    end

    it 'counts the estimated time of each viewing' do
      expect(stats[:by_type]['serie']).to include(minutes: 900, estimated_minutes: 900, rewatch_minutes: 450)
    end

    it 'returns the rewatch time by original language' do
      expect(stats[:by_type]['serie'][:languages].first[:rewatch_minutes]).to eq(450)
    end
  end

  context 'with a movie watched twice and put back in the "À voir" list' do
    before do
      movie = create(:work, work_type: 'movie', runtime: 100)
      mark_watched(movie, watch_count: 2)
      create(:list_work, list: user.lists.find_by!(slug: List::TO_WATCH_SLUG), work: movie)
    end

    it 'does not count it' do
      expect(stats[:total_minutes]).to eq(0)
    end
  end

  context 'with a watched movie without runtime' do
    before { mark_watched(create(:work, work_type: 'movie')) }

    it 'estimates its runtime from the standard one' do
      expect(stats[:by_type]['movie']).to include(minutes: 110, estimated_minutes: 110)
    end
  end

  context 'with a watched series with seasons' do
    let(:serie) { create(:work, work_type: 'serie', runtime: 50) }

    before do
      create_season(serie, 0, episode_count: 3, runtime: 20)
      create_season(serie, 1, episode_count: 10, runtime: 40)
      create_season(serie, 2, episode_count: 8)
      mark_watched(serie)
    end

    it 'counts every episode of the regular seasons' do
      expect(stats[:by_type]['serie']).to include(minutes: 800, units_count: 18, works_count: 1)
    end

    it 'estimates the seasons without runtime from the runtime of the main work' do
      expect(stats[:by_type]['serie'][:estimated_minutes]).to eq(400)
    end

    it 'does not count the progression of its seasons twice' do
      create(:work_progress, user: user, work: serie.seasons.find_by(season_number: 1), current_unit: 4)
      expect(stats[:by_type]['serie'][:units_count]).to eq(18)
    end
  end

  context 'with a watched series with an unknown number of episodes' do
    let(:serie) { create(:work, work_type: 'serie', runtime: 30) }

    before { mark_watched(serie) }

    it 'does not count its time' do
      expect(stats[:by_type]['serie']).to include(minutes: 0, works_count: 1)
    end

    it 'lists the series as to complete' do
      expect(stats[:by_type]['serie'][:uncounted_works]).to eq(
        [{ id: serie.id, title: serie.title, slug: serie.slug, poster: serie.poster }]
      )
    end

    it 'leaves the series out of the languages' do
      expect(stats[:by_type]['serie'][:languages]).to be_empty
    end

    it 'counts the user progression instead' do
      create(:work_progress, user: user, work: serie, current_unit: 5)
      expect(stats[:by_type]['serie']).to include(minutes: 150, uncounted_works: [])
    end
  end

  context 'with a watched series with a season not aired yet' do
    let(:serie) { create(:work, work_type: 'serie', runtime: 30) }

    before do
      create_season(serie, 1, episode_count: 10)
      create_season(serie, 2, episode_count: 0)
      mark_watched(serie)
    end

    it 'counts the aired seasons' do
      expect(stats[:by_type]['serie'][:minutes]).to eq(300)
    end

    it 'does not list the series as to complete' do
      expect(stats[:by_type]['serie'][:uncounted_works]).to be_empty
    end
  end

  context 'with a started anime' do
    before do
      anime = create(:work, work_type: 'anime', episode_count: 12, runtime: 23)
      create(:work_progress, user: user, work: anime, current_unit: 3)
    end

    it 'counts the episodes watched so far' do
      expect(stats[:by_type]['anime']).to include(minutes: 69, units_count: 3, works_count: 1)
    end
  end

  context 'with a started season' do
    before do
      season = create_season(create(:work, work_type: 'anime'), 1, episode_count: 12)
      create(:work_progress, user: user, work: season, current_unit: 2)
    end

    it 'estimates the episodes without runtime from the standard one' do
      expect(stats[:by_type]['anime']).to include(minutes: 48, estimated_minutes: 48)
    end
  end

  context 'with a started season without runtime of a main work with runtime' do
    before do
      season = create_season(create(:work, work_type: 'serie', runtime: 42), 1, episode_count: 10)
      create(:work_progress, user: user, work: season, current_unit: 2)
    end

    it 'estimates the episodes from the runtime of the main work' do
      expect(stats[:by_type]['serie']).to include(minutes: 84, estimated_minutes: 84)
    end
  end

  context 'with a started manga' do
    before do
      manga = create(:work, work_type: 'manga', chapter_count: 100)
      create(:work_progress, user: user, work: manga, current_unit: 10)
    end

    it 'estimates the reading time of the chapters read' do
      expect(stats[:by_type]['manga']).to include(minutes: 50, estimated_minutes: 50, units_count: 10)
    end
  end

  context 'with works of several types' do
    before do
      mark_watched(create(:work, work_type: 'movie', runtime: 100))
      mark_watched(create(:work, work_type: 'movie'))
      anime = create(:work, work_type: 'anime', episode_count: 12, runtime: 20)
      create(:work_progress, user: user, work: anime, current_unit: 6)
    end

    it 'sums the time of every type' do
      expect(stats).to include(total_minutes: 330, estimated_minutes: 110)
    end
  end

  context 'with works of several original languages' do
    before do
      mark_watched(create(:work, work_type: 'movie', runtime: 100, original_language: 'ko'))
      mark_watched(create(:work, work_type: 'movie', runtime: 90, original_language: 'ko'))
      mark_watched(create(:work, work_type: 'movie', runtime: 120, original_language: 'en'))
      mark_watched(create(:work, work_type: 'movie', runtime: 80))
    end

    it 'details the time by language, the most watched first' do
      expect(stats[:by_type]['movie'][:languages]).to eq(
        [{ language: 'ko', minutes: 190, estimated_minutes: 0, rewatch_minutes: 0, works_count: 2 },
         { language: 'en', minutes: 120, estimated_minutes: 0, rewatch_minutes: 0, works_count: 1 },
         { language: nil, minutes: 80, estimated_minutes: 0, rewatch_minutes: 0, works_count: 1 }]
      )
    end
  end

  context 'with works of several genres' do
    let(:drama) { Genre.create!(name: 'Drama', slug: 'drama') }
    let(:comedy) { Genre.create!(name: 'Comedy', slug: 'comedy') }

    before do
      mark_watched(create(:work, work_type: 'movie', runtime: 100, genres: [drama, comedy]))
      mark_watched(create(:work, work_type: 'movie', runtime: 90, genres: [drama]))
    end

    it 'counts each work in each of its genres' do
      expect(stats[:by_type]['movie'][:genres]).to eq(
        [{ slug: 'drama', name: 'Drama', minutes: 190, estimated_minutes: 0, rewatch_minutes: 0, works_count: 2 },
         { slug: 'comedy', name: 'Comedy', minutes: 100, estimated_minutes: 0, rewatch_minutes: 0, works_count: 1 }]
      )
    end
  end

  context 'with a started season of a main work with genres' do
    before do
      main_work = create(:work, work_type: 'anime', genres: [Genre.create!(name: 'Action', slug: 'action')])
      season = create_season(main_work, 1, episode_count: 12, runtime: 20)
      create(:work_progress, user: user, work: season, current_unit: 2)
    end

    it 'counts the season in the genres of its main work' do
      expect(stats[:by_type]['anime'][:genres].pluck(:slug)).to eq(['action'])
    end
  end

  context 'with a work watched by another user' do
    before do
      other_user = create(:user)
      create(:list_work, list: other_user.lists.find_by!(slug: List::WATCHED_SLUG), work: create(:work, runtime: 90))
    end

    it 'does not count it' do
      expect(stats[:total_minutes]).to eq(0)
    end
  end

  it 'returns the standard runtimes used for the estimates' do
    expect(stats[:default_runtimes]).to eq(described_class::DEFAULT_RUNTIMES)
  end
end
