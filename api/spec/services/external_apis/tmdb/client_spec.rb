# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Tmdb::Client do
  describe 'without TMDB token' do
    before { stub_const('ENV', ENV.to_h.except('TMDB_API_TOKEN')) }

    it 'raises a TMDB error, handled like an unavailable TMDB' do
      expect { described_class.new }.to raise_error(ExternalApis::Tmdb::TmdbError, /TMDB_API_TOKEN/)
    end
  end
end
