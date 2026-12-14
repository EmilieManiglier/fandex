# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe Rake::Task do
  subject(:run_import) { Rake::Task['import:anilist:sync_now'].invoke }

  around do |example|
    original = Rake.application
    Rake.application = Rake::Application.new
    Rake::Task.define_task(:environment)
    load Rails.root.join('lib/tasks/import.rake')
    example.run
  ensure
    Rake.application = original
  end

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_WORK_TYPES', anything).and_return('manga,manhwa')
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_PAGES', anything).and_return('20')
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_PAGE_START', anything).and_return('3')
    allow(AnilistSyncJob).to receive(:perform_now)
  end

  [:manga, :manhwa].each do |work_type|
    it "imports #{work_type} with the workflow options without enqueuing jobs" do
      run_import
      expect(AnilistSyncJob).to have_received(:perform_now).with(work_type: work_type, pages: 20, page_start: 3)
    end
  end

  it 'rejects invalid work types before importing' do
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_WORK_TYPES', anything).and_return('movie')
    expect { run_import }.to raise_error(SystemExit)
  end

  it 'rejects invalid pages before importing' do
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_PAGES', anything).and_return('101')
    expect { run_import }.to raise_error(SystemExit)
  end

  it 'resumes an import beyond the page limit' do
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_PAGE_START', anything).and_return('101')
    run_import
    expect(AnilistSyncJob).to have_received(:perform_now).with(work_type: :manga, pages: 20, page_start: 101)
  end

  it 'rejects an invalid starting page before importing' do
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_PAGE_START', anything).and_return('0')
    expect { run_import }.to raise_error(SystemExit)
  end

  it 'does not import with invalid options' do
    allow(ENV).to receive(:fetch).with('ANILIST_SYNC_PAGES', anything).and_return('0')
    suppress(SystemExit) { run_import }
    expect(AnilistSyncJob).not_to have_received(:perform_now)
  end

  it 'refuses to start while another import holds the server lock' do
    Rails.root.join('tmp/anilist-sync.lock').open(File::RDWR | File::CREAT, 0o600) do |lock|
      lock.flock(File::LOCK_EX | File::LOCK_NB)
      expect { run_import }.to raise_error(SystemExit)
    end
  end
end
