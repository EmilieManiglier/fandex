# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbSyncJob, :aggregate_failures do
  let(:result) { { imported: 0, updated: 0, skipped: 0, errors: [], next_page: nil } }

  before do
    allow(WorkImporter).to receive(:call).and_return(result)
  end

  def perform_ignoring_import_errors(**)
    described_class.perform_now(**)
  rescue described_class::ImportError
    nil
  end

  it 'runs successive backfill batches inline and caps the final batch' do
    allow(WorkImporter).to receive(:call).and_return(result.merge(next_page: 11), result)

    described_class.perform_now(media_type: :movies, full_sync: true, max_pages: 12)

    expect(WorkImporter).to have_received(:call).with(hash_including(page_start: 1, pages: 10)).ordered
    expect(WorkImporter).to have_received(:call).with(hash_including(page_start: 11, pages: 2)).ordered
    expect(enqueued_jobs).to be_empty
  end

  it 'logs the page to resume from at the start of each backfill batch' do
    allow(WorkImporter).to receive(:call).and_return(result.merge(next_page: 11), result)
    allow(Rails.logger).to receive(:info).and_call_original

    described_class.perform_now(media_type: :tv, full_sync: true, max_pages: 12)

    expect(Rails.logger).to have_received(:info)
      .with('[TmdbSyncJob] tv - Pages 11 to 12, resume with page_start=11 if interrupted')
  end

  it 'imports movies synchronously for a full sync' do
    described_class.perform_now(media_type: :movies, full_sync: true)

    expect(WorkImporter).to have_received(:call).with(hash_including(media_type: :movies))
  end

  it 'imports tv shows synchronously for a full sync' do
    described_class.perform_now(media_type: :tv, full_sync: true)

    expect(WorkImporter).to have_received(:call).with(hash_including(media_type: :tv))
  end

  it 'stops when the page limit is reached' do
    allow(WorkImporter).to receive(:call).and_return(result.merge(next_page: 11))

    described_class.perform_now(media_type: :movies, full_sync: true, max_pages: 10)

    expect(WorkImporter).to have_received(:call).once
  end

  it 'propagates import failures to the calling command' do
    allow(WorkImporter).to receive(:call).and_return(result.merge(errors: [{ title: 'Movie', error: 'Invalid' }]))

    expect { described_class.perform_now(media_type: :movies) }.to raise_error(described_class::ImportError)
  end

  it 'imports the animes even when the series import fails' do
    failed_import = result.merge(errors: [{ title: 'Show', error: 'Invalid' }])
    allow(WorkImporter).to receive(:call).and_return(failed_import, result)

    perform_ignoring_import_errors(media_type: :tv)

    expect(WorkImporter).to have_received(:call).with(hash_including(work_type: 'anime'))
  end

  it 'goes on with the next batches of a full sync after import errors' do
    failed_batch = result.merge(errors: [{ title: 'Movie', error: 'Invalid' }], next_page: 11)
    allow(WorkImporter).to receive(:call).and_return(failed_batch, result)

    perform_ignoring_import_errors(media_type: :movies, full_sync: true, max_pages: 12)

    expect(WorkImporter).to have_received(:call).with(hash_including(page_start: 11))
  end

  it 'imports the animes from Japan only' do
    described_class.perform_now(media_type: :anime)

    expect(WorkImporter).to have_received(:call).with(hash_including(work_type: 'anime', with_origin_country: 'JP'))
  end
end
