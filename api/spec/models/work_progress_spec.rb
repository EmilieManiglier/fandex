# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkProgress do
  describe 'validations' do
    it 'allows one progression per user and work' do
      progress = create(:work_progress)
      duplicate = build(:work_progress, user: progress.user, work: progress.work)

      expect(duplicate).not_to be_valid
    end

    it 'requires a positive current unit' do
      expect(build(:work_progress, current_unit: -1)).not_to be_valid
    end

    it 'requires an integer current unit' do
      expect(build(:work_progress, current_unit: 1.5)).not_to be_valid
    end

    it 'rejects a current unit above the number of episodes' do
      work = create(:work, work_type: 'anime', episode_count: 12)

      expect(build(:work_progress, work: work, current_unit: 13)).not_to be_valid
    end

    it 'accepts the last chapter' do
      work = create(:work, work_type: 'manhwa', chapter_count: 123)

      expect(build(:work_progress, work: work, current_unit: 123)).to be_valid
    end

    it 'accepts any current unit when the total is unknown' do
      work = create(:work, work_type: 'manga', chapter_count: nil)

      expect(build(:work_progress, work: work, current_unit: 500)).to be_valid
    end

    it 'accepts any current unit when the total is 0' do
      work = create(:work, work_type: 'serie', episode_count: 0)

      expect(build(:work_progress, work: work, current_unit: 3)).to be_valid
    end

    it 'rejects a main work with seasons, tracked season by season' do
      work = create(:work, work_type: 'serie', episode_count: nil)
      create(:work, work_type: 'serie', parent_work: work, season_number: 1, episode_count: 10)

      expect(build(:work_progress, work: work)).not_to be_valid
    end

    it 'rejects a movie' do
      expect(build(:work_progress, work: create(:work, work_type: 'movie'))).not_to be_valid
    end
  end

  describe '#percentage' do
    it 'returns the rounded percentage of the work completed' do
      work = create(:work, work_type: 'manga', chapter_count: 123)

      expect(build(:work_progress, work: work, current_unit: 55).percentage).to eq(45)
    end

    it 'returns nil when the total is unknown' do
      work = create(:work, work_type: 'manga', chapter_count: nil)

      expect(build(:work_progress, work: work, current_unit: 55).percentage).to be_nil
    end

    it 'returns nil when the total is 0' do
      work = create(:work, work_type: 'serie', episode_count: 0)

      expect(build(:work_progress, work: work, current_unit: 3).percentage).to be_nil
    end

    it 'is capped at 100 when the total was lowered below the progression' do
      progress = create(:work_progress, work: create(:work, work_type: 'manga', chapter_count: 100), current_unit: 100)
      progress.work.update!(chapter_count: 80)

      expect(progress.reload.percentage).to eq(100)
    end
  end

  describe '.track' do
    let(:user) { create(:user) }
    let(:work) { create(:work, work_type: 'manga', chapter_count: 123) }

    it 'creates the progression' do
      described_class.track(user: user, work: work, current_unit: 55)

      expect(user.work_progresses.find_by(work: work).current_unit).to eq(55)
    end

    it 'updates the existing progression without duplicating it' do
      create(:work_progress, user: user, work: work, current_unit: 10)
      described_class.track(user: user, work: work, current_unit: 11)

      expect(user.work_progresses.where(work: work).pluck(:current_unit)).to eq([11])
    end

    it 'returns the errors of an invalid progression' do
      progress = described_class.track(user: user, work: work, current_unit: 124)

      expect(progress.errors[:current_unit]).to be_present
    end

    def sql_queries_during(&)
      queries = []
      ActiveSupport::Notifications.subscribed(->(*, payload) { queries << payload[:sql] }, 'sql.active_record', &)
      queries
    end

    it 'locks the user row to serialize concurrent requests' do
      queries = sql_queries_during { described_class.track(user: user, work: work, current_unit: 1) }

      expect(queries).to include(a_string_matching(/FROM "users".*FOR UPDATE/))
    end
  end

  describe '.track adding the started work to the "Vu" list' do
    let(:user) { create(:user) }
    let(:watched_list) { user.lists.find_by!(slug: List::WATCHED_SLUG) }
    let(:work) { create(:work, work_type: 'manga', chapter_count: 10) }

    it 'adds a work from the first chapter read' do
      described_class.track(user: user, work: work, current_unit: 1)

      expect(watched_list.works).to include(work)
    end

    it 'adds a work whose total is unknown' do
      unknown_total_work = create(:work, work_type: 'manga', chapter_count: nil)
      described_class.track(user: user, work: unknown_total_work, current_unit: 1)

      expect(watched_list.works).to include(unknown_total_work)
    end

    it 'does not add a work without any chapter read' do
      described_class.track(user: user, work: work, current_unit: 0)

      expect(watched_list.works).not_to include(work)
    end

    it 'removes the work from the "À voir" list' do
      user.lists.find_by!(slug: List::TO_WATCH_SLUG).list_works.create!(work: work)
      described_class.track(user: user, work: work, current_unit: 1)

      expect(user.lists.find_by!(slug: List::TO_WATCH_SLUG).works).not_to include(work)
    end

    it 'keeps the work once in the list when the progression goes on' do
      described_class.track(user: user, work: work, current_unit: 1)
      described_class.track(user: user, work: work, current_unit: 2)

      expect(watched_list.list_works.where(work: work).count).to eq(1)
    end

    it 'leaves the work in "À voir" when the user moved it back there while going on' do
      described_class.track(user: user, work: work, current_unit: 1)
      to_watch_list = user.lists.find_by!(slug: List::TO_WATCH_SLUG)
      to_watch_list.list_works.create!(work: work)
      described_class.track(user: user, work: work, current_unit: 2)

      expect(to_watch_list.works).to include(work)
    end

    it 'adds the work back when its last chapter is read after the user removed it from "Vu"' do
      described_class.track(user: user, work: work, current_unit: 3)
      watched_list.list_works.destroy_all
      described_class.track(user: user, work: work, current_unit: 10)

      expect(watched_list.works).to include(work)
    end

    it 'moves the work from "À voir" to "Vu" when its last chapter is read' do
      described_class.track(user: user, work: work, current_unit: 3)
      to_watch_list = user.lists.find_by!(slug: List::TO_WATCH_SLUG)
      to_watch_list.list_works.create!(work: work)
      described_class.track(user: user, work: work, current_unit: 10)

      expect(to_watch_list.works).not_to include(work)
    end

    it 'does not add the work back when the progression goes on before the last chapter' do
      described_class.track(user: user, work: work, current_unit: 3)
      watched_list.list_works.destroy_all
      described_class.track(user: user, work: work, current_unit: 9)

      expect(watched_list.works).not_to include(work)
    end

    it 'does not add the work back when the last chapter was already read' do
      described_class.track(user: user, work: work, current_unit: 10)
      watched_list.list_works.destroy_all
      described_class.track(user: user, work: work, current_unit: 10)

      expect(watched_list.works).not_to include(work)
    end

    it 'adds the work again when started over from 0' do
      described_class.track(user: user, work: work, current_unit: 1)
      described_class.track(user: user, work: work, current_unit: 0)
      watched_list.list_works.destroy_all
      described_class.track(user: user, work: work, current_unit: 1)

      expect(watched_list.works).to include(work)
    end

    it 'adds the main work of a season' do
      main_work = create(:work, work_type: 'serie', episode_count: nil)
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, episode_count: 5)
      season = create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 5)
      described_class.track(user: user, work: season, current_unit: 1)

      expect(watched_list.works).to eq([main_work])
    end

    it 'does nothing when the user deleted the list before default lists were locked' do
      watched_list.delete

      expect(described_class.track(user: user, work: work, current_unit: 1).errors).to be_empty
    end
  end

  describe '.summary_for' do
    let(:user) { create(:user) }
    let(:work) { create(:work, work_type: 'serie', episode_count: nil) }
    let!(:first_season) { create(:work, work_type: 'serie', parent_work: work, season_number: 1, episode_count: 10) }
    let!(:second_season) { create(:work, work_type: 'serie', parent_work: work, season_number: 2, episode_count: 30) }

    it 'returns the progression of a work without seasons' do
      progress = create(:work_progress, user: user, current_unit: 3)

      expect(described_class.summary_for(user: user, work: progress.work)).to include(current_unit: 3, total: 24)
    end

    it 'sums the progressions of the seasons of a main work' do
      create(:work_progress, user: user, work: first_season, current_unit: 10)
      create(:work_progress, user: user, work: second_season, current_unit: 10)

      expect(described_class.summary_for(user: user, work: work)).to eq(
        current_unit: 20, total: 40, unit: 'episode', percentage: 50, completed_seasons: 1, seasons_count: 2
      )
    end

    it 'returns an unknown total when a season has an unknown number of episodes' do
      second_season.update!(episode_count: nil)
      create(:work_progress, user: user, work: first_season, current_unit: 10)

      expect(described_class.summary_for(user: user, work: work)).to include(total: nil, percentage: nil)
    end

    it 'returns nil without any season progression' do
      expect(described_class.summary_for(user: user, work: work)).to be_nil
    end

    it 'returns nil without user' do
      expect(described_class.summary_for(user: nil, work: work)).to be_nil
    end

    it 'ignores the progressions of other users' do
      create(:work_progress, work: first_season, current_unit: 10)

      expect(described_class.summary_for(user: user, work: work)).to be_nil
    end
  end

  describe '.season_status_ids_for' do
    subject(:statuses) do
      described_class.season_status_ids_for(user: user, main_work: main_work, seasons: [first_season, second_season])
    end

    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie') }
    let(:first_season) do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 10)
    end
    let(:second_season) do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, episode_count: 8)
    end

    def add_to_list(slug)
      user.lists.find_by!(slug: slug).list_works.create!(work: main_work)
    end

    it 'returns nil without user' do
      expect(described_class.season_status_ids_for(user: nil, main_work: main_work, seasons: [])).to be_nil
    end

    it 'marks the finished seasons as watched' do
      create(:work_progress, user: user, work: first_season, current_unit: 10)

      expect(statuses['watched']).to eq(Set[first_season.id])
    end

    it 'does not mark the other seasons as watched once the work is in "Vu"' do
      create(:work_progress, user: user, work: first_season, current_unit: 10)
      create(:work_progress, user: user, work: second_season, current_unit: 1)

      expect(statuses['watched']).to eq(Set[first_season.id])
    end

    it 'marks every season as watched for a work in "Vu" without progress' do
      add_to_list(List::WATCHED_SLUG)

      expect(statuses['watched']).to eq(Set[first_season.id, second_season.id])
    end

    it 'marks the seasons as to watch for a work in "À voir"' do
      add_to_list(List::TO_WATCH_SLUG)

      expect(statuses['to-watch']).to eq(Set[first_season.id, second_season.id])
    end
  end

  describe '.next_seasons_for' do
    subject(:next_seasons) { described_class.next_seasons_for(user: user, works: [main_work]) }

    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie') }
    let!(:first_season) do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 1, episode_count: 10)
    end
    let!(:second_season) do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 2, episode_count: 8)
    end

    it 'gives no season when the user has not started the work' do
      expect(next_seasons).to eq({})
    end

    it 'gives the season after the completed ones, to watch' do
      create(:work_progress, user: user, work: first_season, current_unit: 10)

      expect(next_seasons[main_work.id]).to eq(season_number: 2, slug: second_season.slug, status: 'to_watch')
    end

    it 'gives the season in progress' do
      create(:work_progress, user: user, work: first_season, current_unit: 4)

      expect(next_seasons[main_work.id]).to include(season_number: 1, status: 'watching')
    end

    it 'gives no season when every season is completed' do
      create(:work_progress, user: user, work: first_season, current_unit: 10)
      create(:work_progress, user: user, work: second_season, current_unit: 8)

      expect(next_seasons).to eq({})
    end

    it 'leaves out a season not aired yet' do
      create(:work_progress, user: user, work: first_season, current_unit: 10)
      create(:work_progress, user: user, work: second_season, current_unit: 8)
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 3, episode_count: 0)

      expect(next_seasons).to eq({})
    end

    it 'gives no season without user' do
      expect(described_class.next_seasons_for(user: nil, works: [main_work])).to eq({})
    end
  end

  describe '.complete_seasons' do
    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie', episode_count: nil) }
    # The last season is not aired yet: its number of episodes is unknown
    let!(:seasons) do
      [10, 8, nil].each.with_index(1).map do |episode_count, number|
        create(:work, work_type: 'serie', parent_work: main_work, season_number: number, episode_count: episode_count)
      end
    end

    def default_list(slug)
      user.lists.find_by!(slug: slug, is_auto_list: true)
    end

    def remove_episode_counts
      seasons.each { |season| season.update!(episode_count: nil) }
    end

    it 'completes every season with a known number of episodes' do
      create(:work_progress, user: user, work: seasons.first, current_unit: 3)
      described_class.complete_seasons(user: user, work: main_work)

      expect(user.work_progresses.where(work: seasons).pluck(:current_unit)).to contain_exactly(10, 8)
    end

    it 'returns the number of completed seasons' do
      expect(described_class.complete_seasons(user: user, work: main_work)).to eq(2)
    end

    it 'adds the main work to the "Vu" list' do
      described_class.complete_seasons(user: user, work: main_work)

      expect(default_list(List::WATCHED_SLUG).works).to eq([main_work])
    end

    it 'removes the main work from the "À voir" list' do
      default_list(List::TO_WATCH_SLUG).list_works.create!(work: main_work)
      described_class.complete_seasons(user: user, work: main_work)

      expect(default_list(List::TO_WATCH_SLUG).works).to be_empty
    end

    it 'completes nothing when no season has a known number of episodes' do
      remove_episode_counts

      expect(described_class.complete_seasons(user: user, work: main_work)).to eq(0)
    end

    it 'does not add the main work to "Vu" when no season can be completed' do
      remove_episode_counts
      described_class.complete_seasons(user: user, work: main_work)

      expect(default_list(List::WATCHED_SLUG).works).to be_empty
    end
  end
end
