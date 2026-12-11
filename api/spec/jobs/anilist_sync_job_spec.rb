# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AnilistSyncJob do
  let(:result) { { imported: 1, updated: 0, skipped: 0, errors: [], next_page: nil } }

  before do
    allow(WorkImporter).to receive(:call).and_return(result)
  end

  it 'imports the requested work type from AniList and updates existing works' do
    described_class.perform_now(work_type: :manhwa, pages: 3, page_start: 2)
    expect(WorkImporter).to have_received(:call).with(
      source: :anilist, work_type: :manhwa, pages: 3, page_start: 2, update_existing: true
    )
  end

  it 'imports the default number of pages' do
    described_class.perform_now(work_type: :manga)
    expect(WorkImporter).to have_received(:call).with(hash_including(pages: described_class::DEFAULT_PAGES))
  end

  it 'propagates import failures to the calling command' do
    allow(WorkImporter).to receive(:call).and_return(result.merge(errors: [{ title: 'Manga', error: 'Invalid' }]))
    expect { described_class.perform_now(work_type: :manga) }.to raise_error(described_class::ImportError)
  end
end
