# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ListWorkTransfer do
  subject(:move) { described_class.new(list: list, work: work, target_slugs: target_slugs).call }

  let(:user) { create(:user) }
  let(:list) { create(:list, user: user) }
  let(:target) { create(:list, user: user) }
  let(:work) { create(:work) }
  let(:target_slugs) { [target.slug] }

  before { list.works << work }

  context 'with lists of the user' do
    before { move }

    it 'adds the work to the target lists' do
      expect(target.works).to include(work)
    end

    it 'removes the work from the list' do
      expect(list.reload.works).not_to include(work)
    end
  end

  context 'when the same target is given twice' do
    let(:target_slugs) { [target.slug, target.slug] }

    it 'adds the work once' do
      expect { move }.to change { target.reload.list_works_count }.by(1)
    end
  end

  context 'when a target is not a list of the user' do
    let(:target_slugs) { [target.slug, create(:list).slug] }

    it 'raises an error' do
      expect { move }.to raise_error(described_class::Error)
    end
  end

  context 'when the work is not in the list' do
    before { list.list_works.delete_all }

    it 'raises a not found error' do
      expect { move }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  context 'when copying the work' do
    subject(:copy) do
      described_class.new(list: list, work: work, target_slugs: target_slugs, keep_in_list: true).call
    end

    before { copy }

    it 'adds the work to the target lists' do
      expect(target.works).to include(work)
    end

    it 'keeps the work in the list' do
      expect(list.reload.works).to include(work)
    end
  end

  context 'when copying the work from "À voir" to "Vu"' do
    subject(:copy) do
      described_class.new(list: to_watch, work: work, target_slugs: [List::WATCHED_SLUG], keep_in_list: true).call
    end

    let(:to_watch) { user.lists.find_by!(slug: List::TO_WATCH_SLUG) }

    before { to_watch.works << work }

    it 'raises an error, the work cannot stay in "À voir"' do
      expect { copy }.to raise_error(described_class::Error)
    end
  end

  context 'when copying the work to "À voir" while it is in "Vu"' do
    subject(:copy) do
      described_class.new(list: list, work: work, target_slugs: [List::TO_WATCH_SLUG], keep_in_list: true).call
    end

    let(:watched) { user.lists.find_by!(slug: List::WATCHED_SLUG) }

    before do
      watched.works << work
      copy
    end

    it 'removes the work from "Vu"' do
      expect(watched.reload.works).not_to include(work)
    end

    it 'keeps the work in the list' do
      expect(list.reload.works).to include(work)
    end
  end

  context 'when copying the work to a list already holding it' do
    subject(:copy) do
      described_class.new(list: list, work: work, target_slugs: target_slugs, keep_in_list: true).call
    end

    before { target.works << work }

    it 'keeps the work once in the target list' do
      expect { copy }.not_to(change { target.reload.list_works_count })
    end
  end

  context 'when moving a season' do
    # Its main work has another season, so that this one can be in a custom list
    let(:work) do
      main_work = create(:work, work_type: 'serie', seasons: [build(:work, work_type: 'serie', season_number: 2)])
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)
    end

    context 'with a default list as target' do
      let(:target) { user.lists.find_by!(slug: List::WATCHED_SLUG) }

      before { move }

      it 'adds its main work to the default list' do
        expect(target.works).to contain_exactly(work.parent_work)
      end
    end

    context 'with a target list holding its main work' do
      before { target.works << work.parent_work }

      it 'raises an error' do
        expect { move }.to raise_error(described_class::Error)
      end
    end
  end
end
