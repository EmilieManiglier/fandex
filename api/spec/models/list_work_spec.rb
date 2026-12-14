# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ListWork do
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
end
