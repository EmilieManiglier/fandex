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

  context 'when the import of a type fails' do
    let(:error) { TmdbSyncJob::ImportError.new('Movies: 1 import errors') }

    before do
      allow(TmdbSyncJob).to receive(:perform_now).with(hash_including(media_type: :movies)).and_raise(error)
      allow(Sentry).to receive(:capture_exception)
    end

    def run_import_ignoring_failures
      run_import
    rescue TmdbSyncJob::ImportError
      nil
    end

    it 'imports the following types' do
      run_import_ignoring_failures

      expect(TmdbSyncJob).to have_received(:perform_now).with(media_type: :anime, **options)
    end

    it 'reports each failure to Sentry with its own class and backtrace' do
      run_import_ignoring_failures

      expect(Sentry).to have_received(:capture_exception).with(error)
    end

    it 'reports the failing types once every type is done' do
      expect { run_import }.to raise_error(TmdbSyncJob::ImportError, 'Movies: 1 import errors')
    end

    context 'with an unexpected error' do
      let(:error) { ExternalApis::Tmdb::TmdbError.new('Rate limit exceeded') }

      it 'names the failing type' do
        expect { run_import }.to raise_error(TmdbSyncJob::ImportError, 'movie: Rate limit exceeded')
      end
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

  describe 'import:tmdb:anime' do
    subject(:run_anime) { Rake::Task['import:tmdb:anime'].invoke }

    before do
      allow(WorkImporter).to receive(:call).and_return({ imported: 0, updated: 0, skipped: 0, errors: [] })
      allow($stdout).to receive(:puts)
    end

    it 'imports the animes from Japan only' do
      run_anime

      expect(WorkImporter).to have_received(:call).with(hash_including(work_type: 'anime', with_origin_country: 'JP'))
    end
  end

  describe 'import:tmdb:full_import' do
    subject(:run_full_import) { Rake::Task['import:tmdb:full_import'].invoke(1, 1, 1) }

    before do
      allow(WorkImporter).to receive(:call).and_return({ imported: 0, updated: 0, skipped: 0, errors: [] })
      allow($stdout).to receive(:puts)
    end

    it 'imports the animes from Japan only' do
      run_full_import

      expect(WorkImporter).to have_received(:call).with(hash_including(work_type: 'anime', with_origin_country: 'JP'))
    end
  end

  describe 'import:tmdb:releases' do
    subject(:run_releases) { Rake::Task['import:tmdb:releases'].invoke(pages) }

    let(:pages) { nil }
    let(:results) { { movies: { imported: 2, updated: 1 } } }

    before do
      allow(TmdbReleasesSyncJob).to receive(:perform_now).and_return(results)
      allow($stdout).to receive(:puts)
    end

    it 'imports the default number of pages' do
      run_releases

      expect(TmdbReleasesSyncJob).to have_received(:perform_now).with(pages: TmdbReleasesSyncJob::PAGES)
    end

    it 'prints the results' do
      run_releases

      expect($stdout).to have_received(:puts).with('movies: 2 imported, 1 updated')
    end

    context 'with a number of pages' do
      let(:pages) { '10' }

      it 'passes the pages to the job' do
        run_releases

        expect(TmdbReleasesSyncJob).to have_received(:perform_now).with(pages: 10)
      end
    end

    context 'with an invalid number of pages' do
      let(:pages) { '101' }

      it 'aborts before requesting TMDB' do
        expect { run_releases }.to raise_error(SystemExit)
      end
    end
  end

  describe 'import:tmdb:refresh_listed' do
    subject(:run_refresh) { Rake::Task['import:tmdb:refresh_listed'].invoke(limit) }

    let(:limit) { nil }

    before do
      allow(TmdbListedWorksRefreshJob).to receive(:perform_now).and_return({ refreshed: 4, failed: 1 })
      allow($stdout).to receive(:puts)
    end

    it 'refreshes every listed work without limit' do
      run_refresh

      expect(TmdbListedWorksRefreshJob).to have_received(:perform_now).with(limit: nil)
    end

    it 'prints the results' do
      run_refresh

      expect($stdout).to have_received(:puts).with('4 work(s) refreshed, 1 failed')
    end

    context 'with a limit' do
      let(:limit) { '50' }

      it 'passes the limit to the job' do
        run_refresh

        expect(TmdbListedWorksRefreshJob).to have_received(:perform_now).with(limit: 50)
      end
    end
  end

  describe 'import:tmdb:credits' do
    subject(:run_credits) { Rake::Task['import:tmdb:credits'].invoke(limit) }

    let(:limit) { nil }

    before { allow(TmdbCreditsSyncJob).to receive(:perform_now).and_return(3) }

    it 'syncs every pending work without limit' do
      run_credits

      expect(TmdbCreditsSyncJob).to have_received(:perform_now).with(limit: nil)
    end

    context 'with a limit' do
      let(:limit) { '500' }

      it 'passes the limit to the job' do
        run_credits

        expect(TmdbCreditsSyncJob).to have_received(:perform_now).with(limit: 500)
      end
    end

    context 'with a limit from the environment' do
      before { allow(ENV).to receive(:fetch).with('TMDB_CREDITS_LIMIT', nil).and_return('2000') }

      it 'passes the limit to the job' do
        run_credits

        expect(TmdbCreditsSyncJob).to have_received(:perform_now).with(limit: 2000)
      end
    end

    context 'with an invalid limit' do
      let(:limit) { '0' }

      it 'aborts before requesting TMDB' do
        expect { run_credits }.to raise_error(SystemExit)
      end
    end

    context 'while a TMDB sync holds the server lock' do
      it 'refuses to start' do
        File.open(Rails.root.join('tmp/tmdb-sync.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
          lock.flock(File::LOCK_EX | File::LOCK_NB)

          expect { run_credits }.to raise_error(SystemExit)
        end
      end
    end
  end

  describe 'import:tmdb:runtimes' do
    subject(:run_runtimes) { Rake::Task['import:tmdb:runtimes'].invoke(limit) }

    let(:limit) { nil }

    before { allow(TmdbRuntimeSyncJob).to receive(:perform_now).and_return(3) }

    it 'fills every missing runtime without limit' do
      run_runtimes

      expect(TmdbRuntimeSyncJob).to have_received(:perform_now).with(limit: nil)
    end

    context 'with a limit' do
      let(:limit) { '500' }

      it 'passes the limit to the job' do
        run_runtimes

        expect(TmdbRuntimeSyncJob).to have_received(:perform_now).with(limit: 500)
      end
    end

    context 'with a limit from the environment' do
      before { allow(ENV).to receive(:fetch).with('TMDB_RUNTIMES_LIMIT', nil).and_return('2000') }

      it 'passes the limit to the job' do
        run_runtimes

        expect(TmdbRuntimeSyncJob).to have_received(:perform_now).with(limit: 2000)
      end
    end

    context 'with an invalid limit' do
      let(:limit) { '0' }

      it 'aborts before requesting TMDB' do
        expect { run_runtimes }.to raise_error(SystemExit)
      end
    end

    context 'while a TMDB sync holds the server lock' do
      it 'refuses to start' do
        File.open(Rails.root.join('tmp/tmdb-sync.lock'), File::RDWR | File::CREAT, 0o600) do |lock|
          lock.flock(File::LOCK_EX | File::LOCK_NB)

          expect { run_runtimes }.to raise_error(SystemExit)
        end
      end
    end
  end
end
