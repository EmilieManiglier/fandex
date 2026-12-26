# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ListWork do
  describe 'seasons' do
    let(:main_work) { create(:work, work_type: 'serie') }
    let!(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }
    let(:list) { create(:list) }

    context 'when the main work has several seasons' do
      before { create(:work, work_type: 'serie', parent_work: main_work, season_number: 2) }

      it 'can be in a custom list' do
        expect(build(:list_work, list: list, work: season)).to be_valid
      end

      it 'cannot be in a default list' do
        expect(build(:list_work, list: list.user.favorites_list, work: season)).not_to be_valid
      end

      it 'cannot be in a list holding its main work' do
        list.works << main_work

        expect(build(:list_work, list: list, work: season)).not_to be_valid
      end

      it 'is replaced by its main work added to the same list' do
        list.works << season
        list.works << main_work

        expect(list.reload.works).to contain_exactly(main_work)
      end
    end

    it 'cannot be listed when it is the only season of its main work' do
      expect(build(:list_work, list: list, work: season)).not_to be_valid
    end
  end

  describe 'exclusive default lists' do
    let(:user) { create(:user) }
    let(:work) { create(:work) }
    let(:to_watch_list) { user.lists.find_by(slug: 'to-watch') }
    let(:watched_list) { user.lists.find_by(slug: 'watched') }

    context 'when adding a work to watched while it is in to watch' do
      before do
        to_watch_list.works << work
        watched_list.works << work
      end

      it 'removes the work from to watch' do
        expect(to_watch_list.reload.works).not_to include(work)
      end

      it 'keeps the work in watched' do
        expect(watched_list.reload.works).to include(work)
      end

      it 'updates the to watch works count' do
        expect(to_watch_list.reload.list_works_count).to eq(0)
      end
    end

    context 'when adding a work to to watch while it is in watched' do
      before do
        watched_list.works << work
        to_watch_list.works << work
      end

      it 'removes the work from watched' do
        expect(watched_list.reload.works).not_to include(work)
      end
    end

    context 'when another user has the work in to watch' do
      let(:other_to_watch_list) { create(:user).lists.find_by(slug: 'to-watch') }

      before do
        other_to_watch_list.works << work
        watched_list.works << work
      end

      it 'does not change the other user list' do
        expect(other_to_watch_list.reload.works).to include(work)
      end
    end

    context 'when a custom list reuses the slug of the deleted to watch list' do
      let(:custom_to_watch_list) { create(:list, user: user, name: 'To watch') }

      before do
        # Deleted before default lists were locked: delete bypasses the callback preventing it
        to_watch_list.delete
        custom_to_watch_list.works << work
        watched_list.works << work
      end

      it 'keeps the work in the custom list' do
        expect(custom_to_watch_list.reload.works).to include(work)
      end
    end

    context 'when adding a work to a custom list' do
      let(:custom_list) { create(:list, user: user) }

      before do
        to_watch_list.works << work
        custom_list.works << work
      end

      it 'keeps the work in to watch' do
        expect(to_watch_list.reload.works).to include(work)
      end
    end
  end

  describe 'concurrent additions to exclusive lists' do
    # Real concurrency needs one committed connection per thread, so records are cleaned up manually
    self.use_transactional_tests = false

    let!(:user) { create(:user) }
    let!(:work) { create(:work) }
    let!(:term_ids) { user.term_ids }

    after do
      user.destroy!
      # The acceptances of a deleted user are kept anonymized. Destroyed, so that the counter cache of the terms
      # (checked before destroying them) is updated
      UserTerm.where(term_id: term_ids).destroy_all
      Term.where(id: term_ids).destroy_all
      work.destroy!
    end

    def add_work(slug)
      create(:list_work, list: user.lists.find_by!(slug: slug), work: work)
    end

    def add_work_holding_transaction_open(slug, inserted)
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ActiveRecord::Base.transaction do
            add_work(slug)
            inserted << true
            # Keep the insert uncommitted while the other transaction adds the work
            sleep 0.5
          end
        end
      end
    end

    def add_work_once_inserted(slug, inserted)
      Thread.new do
        inserted.pop
        ActiveRecord::Base.connection_pool.with_connection { add_work(slug) }
      end
    end

    it 'keeps the work in only one of the two lists' do
      inserted = Queue.new
      threads = [add_work_holding_transaction_open('to-watch', inserted), add_work_once_inserted('watched', inserted)]
      threads.each(&:join)

      expect(described_class.joins(:list).where(work: work).pluck('lists.slug')).to eq(['watched'])
    end
  end

  describe '.status_slug_for' do
    let(:user) { create(:user) }
    let(:work) { create(:work) }

    it 'returns the slug of the "Vu" list holding the work' do
      create(:list_work, list: user.lists.find_by!(slug: List::WATCHED_SLUG), work: work)
      expect(described_class.status_slug_for(user: user, work: work)).to eq(List::WATCHED_SLUG)
    end

    it 'returns the slug of the "À voir" list holding the work' do
      create(:list_work, list: user.lists.find_by!(slug: List::TO_WATCH_SLUG), work: work)
      expect(described_class.status_slug_for(user: user, work: work)).to eq(List::TO_WATCH_SLUG)
    end

    it 'ignores the other lists of the user' do
      create(:list_work, list: user.favorites_list, work: work)
      expect(described_class.status_slug_for(user: user, work: work)).to be_nil
    end

    it 'returns nil without user' do
      expect(described_class.status_slug_for(user: nil, work: work)).to be_nil
    end
  end

  describe '.work_slugs_by_list' do
    let(:list) { create(:list) }
    let(:work) { create(:work) }

    before { list.works << work }

    it 'returns the work slugs grouped by list' do
      expect(described_class.work_slugs_by_list([list.id])).to eq({ list.id => [work.slug] })
    end
  end

  describe '.preview_works_by_list' do
    let(:list) { create(:list) }
    let(:other_list) { create(:list) }
    let(:works) { create_list(:work, 3) }

    before do
      works.each_with_index { |work, index| create(:list_work, list: list, work: work, created_at: index.days.ago) }
      create(:list_work, list: other_list, work: works.last)
    end

    it 'returns the latest works of each list up to the limit' do
      expect(described_class.preview_works_by_list([list.id], limit: 2)[list.id]).to eq(works.first(2))
    end

    it 'groups the works by list' do
      previews = described_class.preview_works_by_list([list.id, other_list.id])
      expect(previews.keys).to contain_exactly(list.id, other_list.id)
    end
  end
end
