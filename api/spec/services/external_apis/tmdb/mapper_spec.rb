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

  describe '.tv_to_work work type' do
    let(:animation) { { 'name' => 'Animation', 'genre_ids' => [16] } }

    it 'classifies a Japanese animation as an anime' do
      attributes = described_class.tv_to_work(animation.merge('origin_country' => ['JP']))

      expect(attributes[:work_type]).to eq('anime')
    end

    it 'keeps the given work type of a non Japanese animation, e.g. chosen by an admin' do
      attributes = described_class.tv_to_work(animation.merge('origin_country' => ['CN']), work_type: 'anime')

      expect(attributes[:work_type]).to eq('anime')
    end
  end

  describe '.romaji_titles' do
    it 'keeps the latin titles known in Japan' do
      alternative_titles = { 'results' => [
        { 'iso_3166_1' => 'JP', 'title' => 'Mahoutsukai Reimeiki', 'type' => 'Romaji' },
        { 'iso_3166_1' => 'JP', 'title' => '魔法使い黎明期', 'type' => '' },
        { 'iso_3166_1' => 'JP', 'title' => 'Mahoutsukai Reimeiki Special', 'type' => 'special' },
        { 'iso_3166_1' => 'VN', 'title' => 'Bình Minh Của Phù Thủy', 'type' => '' }
      ] }

      expect(described_class.romaji_titles(alternative_titles)).to eq(['Mahoutsukai Reimeiki'])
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

  describe '.credits' do
    context 'with a movie' do
      subject(:credits) { described_class.credits(details, :movie) }

      let(:details) do
        {
          'credits' => {
            'cast' => [
              { 'name' => 'Carrie-Anne Moss', 'character' => 'Trinity', 'profile_path' => nil, 'order' => 1 },
              { 'id' => 6384, 'name' => 'Keanu Reeves', 'original_name' => 'Keanu Reeves', 'character' => 'Neo',
                'profile_path' => '/keanu.jpg', 'order' => 0 }
            ],
            'crew' => [
              { 'id' => 9340, 'name' => 'Lana Wachowski', 'job' => 'Director' },
              { 'id' => 9340, 'name' => 'Lana Wachowski', 'job' => 'Writer' },
              { 'name' => 'Joel Silver', 'job' => 'Producer' }
            ]
          },
          'keywords' => { 'keywords' => [{ 'name' => 'artificial intelligence' }, { 'name' => 'dystopia' }] }
        }
      end

      it 'maps the cast in billing order' do
        expect(credits[:cast_members].pluck('name')).to eq(['Keanu Reeves', 'Carrie-Anne Moss'])
      end

      it 'maps the TMDB id, names, character and photo of an actor' do
        expect(credits[:cast_members].first).to eq(
          'id' => 6384, 'name' => 'Keanu Reeves', 'original_name' => 'Keanu Reeves', 'character' => 'Neo',
          'photo' => 'https://image.tmdb.org/t/p/w185/keanu.jpg'
        )
      end

      it 'keeps the directors only as crew' do
        expect(credits[:crew_members].map { |member| member.values_at('id', 'name', 'job') })
          .to eq([[9340, 'Lana Wachowski', 'director']])
      end

      it 'maps the keywords' do
        expect(credits[:keywords]).to eq(['artificial intelligence', 'dystopia'])
      end

      it 'keeps the first billed actors only' do
        details['credits']['cast'] = Array.new(20) { |index| { 'name' => "Actor #{index}", 'order' => index } }
        expect(credits[:cast_members].size).to eq(described_class::MAX_CAST_MEMBERS)
      end
    end

    context 'with a TV show' do
      subject(:credits) { described_class.credits(details, :tv) }

      let(:details) do
        {
          'created_by' => [{ 'id' => 9813, 'name' => 'David Benioff' }],
          'aggregate_credits' => {
            'cast' => [
              {
                'name' => 'Emilia Clarke', 'profile_path' => nil, 'order' => 0,
                'roles' => [{ 'character' => 'Daenerys', 'episode_count' => 62 },
                            { 'character' => '', 'episode_count' => 1 }]
              }
            ],
            'crew' => [{ 'id' => 2_025_383, 'name' => '平野宏樹', 'jobs' => [{ 'job' => 'Series Director' }] }]
          },
          'keywords' => { 'results' => [{ 'name' => 'dragon' }] }
        }
      end

      it 'maps the main role of an actor' do
        expect(credits[:cast_members].first['character']).to eq('Daenerys')
      end

      it 'removes the voice mention from the character of a voice actor' do
        details['aggregate_credits']['cast'].first['roles'].first['character'] = 'Daenerys (voice)'
        expect(credits[:cast_members].first['character']).to eq('Daenerys')
      end

      it 'maps the creators as crew' do
        expect(credits[:crew_members].map { |member| member.values_at('id', 'name', 'job') })
          .to eq([[9813, 'David Benioff', 'creator']])
      end

      it 'falls back on the series directors without creator' do
        details['created_by'] = []
        expect(credits[:crew_members].map { |member| member.values_at('id', 'name', 'job') })
          .to eq([[2_025_383, '平野宏樹', 'director']])
      end

      it 'maps the keywords' do
        expect(credits[:keywords]).to eq(['dragon'])
      end
    end

    context 'with people named in a non-latin script' do
      let(:details) do
        {
          'aggregate_credits' => {
            'cast' => [{ 'id' => 1, 'name' => 'Yumi Uchiyama', 'order' => 0,
                         'roles' => [{ 'character' => 'ルーデウス', 'episode_count' => 23 }] }],
            'crew' => [{ 'id' => 2_025_383, 'name' => '平野宏樹', 'jobs' => [{ 'job' => 'Series Director' }] }]
          }
        }
      end
      let(:english_details) do
        {
          'aggregate_credits' => {
            'cast' => [{ 'id' => 1, 'name' => 'Uchiyama Yumi',
                         'roles' => [{ 'character' => 'Rudeus Greyrat', 'episode_count' => 23 }] }],
            'crew' => [{ 'id' => 2_025_383, 'name' => 'Hiroki Hirano' }]
          }
        }
      end

      it 'needs their English names' do
        expect(described_class.english_names_needed?(details, :tv)).to be(true)
      end

      it 'replaces the unreadable names by the English ones' do
        expect(described_class.credits(details, :tv, english_details: english_details)[:crew_members].first['name'])
          .to eq('Hiroki Hirano')
      end

      it 'keeps the original name of a person renamed in English' do
        details['aggregate_credits']['crew'].first['original_name'] = '平野宏樹'
        crew = described_class.credits(details, :tv, english_details: english_details)[:crew_members]
        expect(crew.first['original_name']).to eq('平野宏樹')
      end

      it 'keeps the readable names' do
        expect(described_class.credits(details, :tv, english_details: english_details)[:cast_members].first['name'])
          .to eq('Yumi Uchiyama')
      end

      it 'replaces the unreadable characters by the English ones' do
        expect(described_class.credits(details, :tv,
                                       english_details: english_details)[:cast_members].first['character'])
          .to eq('Rudeus Greyrat')
      end

      it 'keeps the original name without readable English name' do
        english_details['aggregate_credits']['crew'].first['name'] = '平野宏樹'
        expect(described_class.credits(details, :tv, english_details: english_details)[:crew_members].first['name'])
          .to eq('平野宏樹')
      end
    end

    it 'needs English names for a character in a non-latin script' do
      details = { 'credits' => { 'cast' => [{ 'id' => 1, 'name' => 'Yumi Uchiyama', 'character' => 'ルーデウス' }] } }
      expect(described_class.english_names_needed?(details, :movie)).to be(true)
    end

    it 'does not need English names when every name is readable' do
      details = { 'credits' => { 'cast' => [{ 'id' => 1, 'name' => 'Keanu Reeves' }] } }
      expect(described_class.english_names_needed?(details, :movie)).to be(false)
    end

    it 'returns empty credits when TMDB has none' do
      expect(described_class.credits({}, :tv)).to eq(cast_members: [], crew_members: [], keywords: [])
    end
  end
end
