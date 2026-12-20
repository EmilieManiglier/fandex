# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Tmdb::Mapper do
  describe '.tv_to_work' do
    it 'marks a show with a future first air date as upcoming' do
      attributes = described_class.tv_to_work(
        {
          'name' => 'Future show',
          'status' => 'Ended',
          'first_air_date' => (Date.current + 1.day).to_s
        }
      )

      expect(attributes[:status]).to eq('upcoming')
    end

    it 'uses the readable localized title when the original title is not latin' do
      attributes = described_class.tv_to_work(
        {
          'id' => 305_227,
          'name' => 'Brothers in Arms',
          'original_name' => '豊臣兄弟！',
          'first_air_date' => '2026-01-04',
          'genre_ids' => [18],
          'origin_country' => ['JP'],
          'vote_average' => 8.6
        }
      )

      expect(attributes[:title]).to eq('Brothers in Arms')
      expect(attributes[:alternative_titles]).to eq(['豊臣兄弟！'])
    end
  end

  describe '.movie_to_work' do
    it 'marks a movie with a future release date as upcoming' do
      attributes = described_class.movie_to_work(
        { 'title' => 'Future movie', 'status' => 'Released', 'release_date' => (Date.current + 1.day).to_s }
      )

      expect(attributes[:status]).to eq('upcoming')
    end

    context 'without French translation of a korean movie' do
      let(:attributes) do
        described_class.movie_to_work(
          { 'title' => '신병 더 무비: 군병원에 귀신이 산다', 'original_title' => '신병 더 무비: 군병원에 귀신이 산다' },
          english_title: 'New Recruit: Haunted Military Hospital'
        )
      end

      it 'uses the English title' do
        expect(attributes[:title]).to eq('New Recruit: Haunted Military Hospital')
      end

      it 'keeps the original title as alternative title' do
        expect(attributes[:alternative_titles]).to eq(['신병 더 무비: 군병원에 귀신이 산다'])
      end
    end

    it 'keeps the original title when TMDB has no English title either' do
      attributes = described_class.movie_to_work({ 'title' => '鬼滅の刃', 'original_title' => '鬼滅の刃' })

      expect(attributes[:title]).to eq('鬼滅の刃')
    end
  end

  describe '.english_title_needed?' do
    it 'is true when no title is in latin script' do
      expect(described_class.english_title_needed?({ 'name' => '鬼滅の刃', 'original_name' => '鬼滅の刃' }, :tv))
        .to be(true)
    end

    it 'is false when the French title is in latin script' do
      expect(described_class.english_title_needed?({ 'title' => 'Parasite', 'original_title' => '기생충' }, :movie))
        .to be(false)
    end

    it 'is false without any title' do
      expect(described_class.english_title_needed?({}, :movie)).to be(false)
    end
  end

  describe '.readable_title?' do
    it 'is true for a title in latin script' do
      expect(described_class.readable_title?('Parasite')).to be(true)
    end

    it 'is true for a title mostly in latin script' do
      expect(described_class.readable_title?('劇場版 ONE PIECE')).to be(true)
    end

    it 'is false for a title mostly in another script' do
      expect(described_class.readable_title?('鬼滅の刃 柱稽古編 2nd')).to be(false)
    end

    it 'is false without letters' do
      expect(described_class.readable_title?('1917')).to be(false)
    end
  end

  describe '.movie_runtime' do
    it 'returns the runtime of the movie' do
      expect(described_class.movie_runtime('runtime' => 112)).to eq(112)
    end

    it 'returns nil when TMDB has no runtime' do
      expect(described_class.movie_runtime('runtime' => 0)).to be_nil
    end
  end

  describe '.tv_runtime' do
    it 'averages the episode runtimes of the show' do
      expect(described_class.tv_runtime('episode_run_time' => [42, 47])).to eq(45)
    end

    it 'falls back to the runtime of the last aired episode' do
      expect(described_class.tv_runtime('episode_run_time' => [], 'last_episode_to_air' => { 'runtime' => 24 }))
        .to eq(24)
    end

    it 'falls back to the runtime of the next episode' do
      expect(described_class.tv_runtime('last_episode_to_air' => nil, 'next_episode_to_air' => { 'runtime' => 50 }))
        .to eq(50)
    end

    it 'returns nil when TMDB has no runtime' do
      expect(described_class.tv_runtime('episode_run_time' => [])).to be_nil
    end
  end

  describe '.season_runtime' do
    it 'averages the known episode runtimes of the season' do
      episodes = [{ 'runtime' => 23 }, { 'runtime' => nil }, { 'runtime' => 26 }]
      expect(described_class.season_runtime('episodes' => episodes)).to eq(25)
    end

    it 'returns nil when no episode has a runtime' do
      expect(described_class.season_runtime('episodes' => [{ 'runtime' => nil }])).to be_nil
    end
  end
end
