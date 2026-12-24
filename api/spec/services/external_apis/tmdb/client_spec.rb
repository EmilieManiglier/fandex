# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Tmdb::Client do
  describe 'without TMDB token' do
    before { stub_const('ENV', ENV.to_h.except('TMDB_API_TOKEN')) }

    it 'raises a TMDB error, handled like an unavailable TMDB' do
      expect { described_class.new }.to raise_error(ExternalApis::Tmdb::TmdbError, /TMDB_API_TOKEN/)
    end
  end

  describe '#english_title' do
    before { stub_const('ENV', ENV.to_h.merge('TMDB_API_TOKEN' => 'token')) }

    it 'returns the English title of a movie' do
      stub_request(:get, 'https://api.themoviedb.org/3/movie/1691865?language=en-US')
        .to_return(status: 200, body: { title: 'New Recruit: Haunted Military Hospital' }.to_json,
                   headers: { 'Content-Type' => 'application/json' })

      expect(described_class.new.english_title(:movie, 1_691_865)).to eq('New Recruit: Haunted Military Hospital')
    end

    it 'returns the English name of a TV show' do
      stub_request(:get, 'https://api.themoviedb.org/3/tv/85937?language=en-US')
        .to_return(status: 200, body: { name: 'Demon Slayer: Kimetsu no Yaiba' }.to_json,
                   headers: { 'Content-Type' => 'application/json' })

      expect(described_class.new.english_title(:tv, 85_937)).to eq('Demon Slayer: Kimetsu no Yaiba')
    end
  end

  describe '#genres' do
    before { stub_const('ENV', ENV.to_h.merge('TMDB_API_TOKEN' => 'token')) }

    it 'returns the French genres of a kind' do
      stub_request(:get, 'https://api.themoviedb.org/3/genre/tv/list?language=fr-FR')
        .to_return(status: 200, body: { genres: [{ id: 16, name: 'Animation' }] }.to_json,
                   headers: { 'Content-Type' => 'application/json' })

      expect(described_class.new.genres(:tv)).to eq([{ 'id' => 16, 'name' => 'Animation' }])
    end
  end

  describe '#details_with_credits' do
    before { stub_const('ENV', ENV.to_h.merge('TMDB_API_TOKEN' => 'token')) }

    it 'appends the credits and keywords to the movie details' do
      stub_request(:get, 'https://api.themoviedb.org/3/movie/603?append_to_response=credits,keywords&language=fr-FR')
        .to_return(status: 200, body: { id: 603 }.to_json, headers: { 'Content-Type' => 'application/json' })

      expect(described_class.new.details_with_credits(:movie, 603)).to eq('id' => 603)
    end

    it 'requests the details in the given language' do
      stub_request(:get, 'https://api.themoviedb.org/3/movie/603?append_to_response=credits,keywords&language=en-US')
        .to_return(status: 200, body: { id: 603 }.to_json, headers: { 'Content-Type' => 'application/json' })

      expect(described_class.new.details_with_credits(:movie, 603, language: 'en-US')).to eq('id' => 603)
    end

    it 'appends the aggregated credits and keywords to the TV show details' do
      stub_request(:get, 'https://api.themoviedb.org/3/tv/1399?append_to_response=aggregate_credits,keywords&language=fr-FR')
        .to_return(status: 200, body: { id: 1399 }.to_json, headers: { 'Content-Type' => 'application/json' })

      expect(described_class.new.details_with_credits(:tv, 1399)).to eq('id' => 1399)
    end
  end
end
