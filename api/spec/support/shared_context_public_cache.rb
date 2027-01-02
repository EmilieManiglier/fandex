# frozen_string_literal: true

# The test environment caches nothing (see config/environments/test.rb): a fresh memory store per example
RSpec.shared_context 'with public cache' do
  let(:public_cache_store) { ActiveSupport::Cache::MemoryStore.new }

  before { allow(PublicCache).to receive(:store).and_return(public_cache_store) }
end
