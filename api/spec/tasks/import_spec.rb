# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe Rake::Task, :aggregate_failures do
  subject(:run_import) { Rake::Task['import:tmdb:sync_now'].invoke }

  let(:options) do
    { full_sync: true, pages: 25, page_start: 11, max_pages: 25, minimum_release_date: '2000-01-01' }
  end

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
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_MEDIA_TYPES', anything).and_return('movie,anime')
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_FULL', anything).and_return('true')
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_PAGES', anything).and_return('25')
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_PAGE_START', anything).and_return('11')
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_MINIMUM_RELEASE_DATE', anything).and_return('2000-01-01')
    allow(TmdbSyncJob).to receive(:perform_now)
  end

  it 'passes workflow options to each selected import without enqueuing jobs' do
    run_import

    [:movies, :anime].each do |type|
      expect(TmdbSyncJob).to have_received(:perform_now).with(media_type: type, **options)
    end
  end

  it 'rejects invalid pages before importing' do
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_PAGES', anything).and_return('101')

    expect { run_import }.to raise_error(SystemExit)
    expect(TmdbSyncJob).not_to have_received(:perform_now)
  end

  it 'rejects invalid dates before importing' do
    allow(ENV).to receive(:fetch).with('TMDB_SYNC_MINIMUM_RELEASE_DATE', anything).and_return('2026-02-30')

    expect { run_import }.to raise_error(SystemExit)
    expect(TmdbSyncJob).not_to have_received(:perform_now)
  end

  it 'refuses to start while another import holds the server lock' do
    File.open(Rails.root.join('tmp/tmdb-sync.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
      lock.flock(File::LOCK_EX | File::LOCK_NB)

      expect { run_import }.to raise_error(SystemExit)
    end

    expect(TmdbSyncJob).not_to have_received(:perform_now)
  end
end
