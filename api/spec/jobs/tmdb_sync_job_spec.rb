# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbSyncJob, :aggregate_failures do
  let(:result) { { imported: 0, updated: 0, skipped: 0, errors: [], next_page: nil } }

  before do
    allow(WorkImporter).to receive(:call).and_return(result)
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
end
