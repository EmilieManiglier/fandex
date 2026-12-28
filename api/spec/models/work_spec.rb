# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Work do
  describe 'unit count update date' do
    let(:work) { create(:work, work_type: 'manga', chapter_count: 100, unit_count_updated_on: Date.new(2026, 1, 1)) }

    it 'refuses a date in the future' do
      expect(build(:work, unit_count_updated_on: Date.current + 1)).not_to be_valid
    end

    it 'is moved to today when the count changes without a new date' do
      work.update!(chapter_count: 110)

      expect(work.reload.unit_count_updated_on).to eq(Date.current)
    end

    it 'keeps the date given along with the new count' do
      work.update!(chapter_count: 110, unit_count_updated_on: Date.new(2026, 6, 1))

      expect(work.reload.unit_count_updated_on).to eq(Date.new(2026, 6, 1))
    end

    it 'stays empty when the count changes on a work without date' do
      undated_work = create(:work, work_type: 'manga', chapter_count: 100)
      undated_work.update!(chapter_count: 110)

      expect(undated_work.reload.unit_count_updated_on).to be_nil
    end
  end

  describe '#add_alternative_titles' do
    it 'skips the titles already known whatever their case and accents' do
      work = build(:work, title: 'The Dawn of the Witch', alternative_titles: ['Mahōtsukai Reimeiki'])
      work.add_alternative_titles(['the dawn of the witch', 'Mahotsukai Reimeiki', 'Mahoutsukai Reimeiki'])

      expect(work.alternative_titles).to eq(['Mahōtsukai Reimeiki', 'Mahoutsukai Reimeiki'])
    end
  end

  describe 'tmdb_id uniqueness' do
    it 'rejects a second movie with the same TMDB id' do
      create(:work, work_type: 'movie', tmdb_id: 68_734)

      expect(build(:work, work_type: 'movie', tmdb_id: 68_734)).not_to be_valid
    end

    it 'rejects a series and an anime with the same TMDB id, both TV shows on TMDB' do
      create(:work, work_type: 'serie', tmdb_id: 68_734)

      expect(build(:work, work_type: 'anime', tmdb_id: 68_734)).not_to be_valid
    end

    it 'accepts a movie and a series with the same TMDB id, numbered separately on TMDB' do
      create(:work, work_type: 'serie', tmdb_id: 68_734)

      expect(build(:work, work_type: 'movie', tmdb_id: 68_734)).to be_valid
    end
  end

  describe '.with_tmdb_id' do
    let!(:movie) { create(:work, work_type: 'movie', tmdb_id: 68_734) }

    it 'returns the work of the given TMDB type' do
      create(:work, work_type: 'serie', tmdb_id: 68_734)

      expect(described_class.with_tmdb_id(68_734, :movie)).to eq([movie])
    end
  end

  describe '.with_cast_member' do
    let!(:work) { create(:work, cast_members: [{ 'id' => 6384, 'name' => 'Keanu Reeves' }]) }

    it 'returns the works the person played in' do
      create(:work, cast_members: [{ 'id' => 1, 'name' => 'Someone else' }])

      expect(described_class.with_cast_member(6384)).to eq([work])
    end
  end

  describe 'franchise of a season' do
    let(:main_work) { create(:work) }

    it 'rejects a franchise on a season' do
      expect(build(:work, parent_work: main_work, season_number: 1, franchise: create(:franchise))).not_to be_valid
    end

    it 'accepts a franchise on a main work' do
      expect(build(:work, franchise: create(:franchise))).to be_valid
    end
  end

  describe 'search columns' do
    let(:work) do
      create(:work, title: 'Le Château Ambulant', slug: 'howl', alternative_titles: ['Hauru no Ugoku Shiro'],
                    synopsis: '<p>Une <strong>jeune</strong> chapelière</p>')
    end

    it 'stores the normalized title' do
      expect(work.search_title).to eq('le chateau ambulant')
    end

    it 'stores the normalized alternative titles' do
      expect(work.search_alternative_titles).to eq('hauru no ugoku shiro')
    end

    it 'stores title, alternative titles, slug and plain text synopsis in the search document' do
      expect(work.search_document).to eq("le chateau ambulant\nhauru no ugoku shiro\nhowl\nune jeune chapeliere")
    end

    it 'stores the normalized slug' do
      work.update!(slug: 'Château-Ambulant')

      expect(work.reload).to have_attributes(search_slug: 'chateau ambulant')
    end

    it 'fills a missing search column on the next save' do
      described_class.where(id: work.id).update_all(search_slug: nil) # rubocop:disable Rails/SkipsModelValidations
      described_class.find(work.id).update!(status: 'ongoing')

      expect(work.reload.search_slug).to eq('howl')
    end

    it 'refreshes the search document when the synopsis changes' do
      work.update!(synopsis: '<p>Un sortilège</p>')

      expect(work.reload.search_document).to end_with('un sortilege')
    end

    it 'refreshes the search columns when the title changes' do
      work.update!(title: 'Howl’s Moving Castle')

      expect(work.reload.search_title).to eq('howl s moving castle')
    end

    it 'does not load the synopsis when saving other attributes' do
      reloaded_work = described_class.find(work.id)
      reloaded_work.update!(status: 'ongoing')

      expect(reloaded_work.association(:rich_text_synopsis)).not_to be_loaded
    end
  end

  describe '.search' do
    let!(:it_movie) { create(:work, title: 'It', slug: 'it-movie', synopsis: 'A clown') }
    let!(:bit_movie) { create(:work, title: 'Little Bit', slug: 'little-bit', synopsis: 'It happens') }

    it 'matches titles starting with a short term only' do
      expect(described_class.search('it')).to contain_exactly(it_movie)
    end

    it 'matches anywhere in the document from three characters' do
      expect(described_class.search('bit')).to contain_exactly(bit_movie)
    end

    it 'returns every work for a blank term' do
      expect(described_class.search('  ')).to contain_exactly(it_movie, bit_movie)
    end
  end

  describe 'search by cast and crew' do
    let!(:matrix) do
      create(:work, title: 'Matrix', cast_members: [{ 'id' => 6384, 'name' => 'Keanu Reeves' }],
                    crew_members: [{ 'id' => 9340, 'name' => 'Lana Wachowski', 'job' => 'director' }])
    end

    it 'fills the search column when the credits change' do
      expect(matrix.search_people).to include('keanu reeves')
    end

    it 'matches the name of a cast member' do
      expect(described_class.search('Keanu Reeves')).to contain_exactly(matrix)
    end

    it 'matches the name of a crew member' do
      expect(described_class.search('wachowski')).to contain_exactly(matrix)
    end

    it 'matches a two word name in the reverse order' do
      expect(described_class.search('reeves keanu')).to contain_exactly(matrix)
    end

    it 'does not add up the words of two people' do
      expect(described_class.search('keanu wachowski')).to be_empty
    end
  end

  describe '#person_matching' do
    let(:work) do
      build(:work, cast_members: [{ 'id' => 1, 'name' => 'Yumi Uchiyama', 'original_name' => '内山夕実' }],
                   crew_members: [{ 'id' => 2, 'name' => 'Hiroki Hirano', 'job' => 'director' }])
    end

    it 'returns the cast member whose name holds the term' do
      expect(work.person_matching('uchiyama')).to eq(name: 'Yumi Uchiyama', role: 'cast')
    end

    it 'returns the person matched by their original name' do
      expect(work.person_matching('内山夕実')).to eq(name: 'Yumi Uchiyama', role: 'cast')
    end

    it 'returns the crew member whose name holds the term' do
      expect(work.person_matching('hirano')).to eq(name: 'Hiroki Hirano', role: 'crew')
    end

    it 'returns nil when nobody matches' do
      expect(work.person_matching('matrix')).to be_nil
    end
  end

  describe 'search by custom slug with accents' do
    let!(:deja_vu) { create(:work, title: 'Another Title', slug: 'déjà-vu', synopsis: nil, alternative_titles: []) }

    it 'finds the work with an unaccented slug' do
      expect(described_class.search('deja-vu')).to contain_exactly(deja_vu)
    end

    it 'finds the work with the accented slug' do
      expect(described_class.search('déjà-vu')).to contain_exactly(deja_vu)
    end

    it 'ranks a slug match with alternative title matches, above synopsis matches' do
      synopsis_match = create(:work, title: 'Synopsis Match', synopsis: 'Un étrange déjà-vu', alternative_titles: [])

      expect(described_class.search('deja-vu').order_by_search_relevance('deja-vu')).to eq([deja_vu, synopsis_match])
    end
  end

  describe '.excluding_hidden_content' do
    let!(:korean_movie) { create(:work, work_type: 'movie', original_language: 'ko') }
    let!(:french_movie) { create(:work, work_type: 'movie', original_language: 'fr') }
    let!(:korean_serie) { create(:work, work_type: 'serie', original_language: 'ko') }
    let!(:indonesian_movie) { create(:work, work_type: 'movie', original_language: 'id') }
    let!(:movie_without_language) { create(:work, work_type: 'movie', original_language: nil) }

    it 'excludes the hidden languages of a work type only' do
      expect(described_class.excluding_hidden_content({ 'movie' => ['ko'] }))
        .to contain_exactly(french_movie, korean_serie, indonesian_movie, movie_without_language)
    end

    it 'groups the other and unknown languages' do
      expect(described_class.excluding_hidden_content({ 'movie' => ['other'] }))
        .to contain_exactly(korean_movie, french_movie, korean_serie)
    end

    it 'excludes a whole work type when all its languages are hidden' do
      expect(described_class.excluding_hidden_content({ 'movie' => described_class::CONTENT_LANGUAGES }))
        .to contain_exactly(korean_serie)
    end

    it 'keeps every work without hidden content' do
      expect(described_class.excluding_hidden_content({})).to contain_exactly(
        korean_movie, french_movie, korean_serie, indonesian_movie, movie_without_language
      )
    end
  end

  describe '.order_by_search_relevance' do
    let!(:prefix_match) { create(:work, title: '100% Wolf: Legend of the Moonstone') }
    let!(:exact_match) { create(:work, title: '100% Wolf') }

    it 'ranks the exact title first even with LIKE wildcards in the term' do
      expect(described_class.search('100% wolf').order_by_search_relevance('100% wolf')).to eq(
        [exact_match, prefix_match]
      )
    end
  end

  describe 'AniList fields' do
    it 'requires a unique AniList id' do
      create(:work, anilist_id: 42)
      expect(build(:work, anilist_id: 42)).not_to be_valid
    end

    it 'includes the AniList rating in the global rating' do
      work = create(:work, tmdb_rating: 6.0)
      work.update!(anilist_rating: 8.0)
      expect(work.reload.global_rating).to eq(7.0)
    end
  end

  describe 'slug generation' do
    it 'reports a missing title instead of failing' do
      expect(build(:work, title: nil, slug: nil)).not_to be_valid
    end
  end

  describe '#tracked_by_seasons?' do
    let(:main_work) { create(:work, work_type: 'serie') }

    it 'is true for a main work with seasons' do
      create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)

      expect(main_work).to be_tracked_by_seasons
    end

    it 'is false for a main work without seasons' do
      expect(main_work).not_to be_tracked_by_seasons
    end

    it 'is false for a season' do
      season = create(:work, work_type: 'serie', parent_work: main_work, season_number: 1)

      expect(season).not_to be_tracked_by_seasons
    end
  end

  describe 'ratings of a main work with seasons' do
    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie', tmdb_rating: nil) }
    let(:first_season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }
    let(:second_season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 2) }

    context 'when the user rated the seasons' do
      before do
        create(:work_rating, user: user, work: first_season, score: 6.0)
        create(:work_rating, user: user, work: second_season, score: 9.0)
      end

      it 'gives the average of the user season ratings as the user score' do
        expect(main_work.user_score(user)).to eq(7.5)
      end

      it 'averages the season ratings of each user in the global rating' do
        create(:work_rating, work: first_season, score: 9.5)

        expect(main_work.reload.global_rating).to eq(8.5)
      end
    end

    # Main works rated before having several seasons keep their ratings
    def insert_main_work_rating(score)
      build(:work_rating, user: user, work: main_work, score: score).save!(validate: false)
    end

    context 'when the user only rated the main work before it had seasons' do
      before do
        first_season
        second_season
        insert_main_work_rating(4.0)
      end

      it 'keeps that rating as the user score' do
        expect(main_work.user_score(user)).to eq(4.0)
      end
    end

    context 'when the user rated both the main work and its seasons' do
      before do
        create(:work_rating, user: user, work: first_season, score: 8.0)
        insert_main_work_rating(4.0)
      end

      it 'prefers the season ratings' do
        expect(main_work.user_score(user)).to eq(8.0)
      end
    end

    it 'has no user score without user' do
      expect(main_work.user_score(nil)).to be_nil
    end
  end

  describe 'first season of a main work' do
    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie') }

    def create_season(number, episode_count: 10)
      create(:work, work_type: 'serie', parent_work: main_work, season_number: number, episode_count: episode_count)
    end

    context 'when the main work was rated' do
      before { create(:work_rating, user: user, work: main_work, score: 7.0) }

      it 'moves the rating to the first season' do
        expect(create_season(1).work_ratings.find_by(user: user).score).to eq(7.0)
      end

      it 'removes the rating of the main work' do
        create_season(1)

        expect(main_work.work_ratings).to be_empty
      end
    end

    context 'when the main work was tracked' do
      before { create(:work_progress, user: user, work: main_work, current_unit: 4) }

      it 'moves the progression to the first season' do
        expect(create_season(1).work_progresses.find_by(user: user).current_unit).to eq(4)
      end

      it 'caps the progression to the number of episodes of the season' do
        expect(create_season(1, episode_count: 3).work_progresses.find_by(user: user).current_unit).to eq(3)
      end
    end

    context 'when the specials are created before the first season' do
      before { build(:work_rating, user: user, work: main_work, score: 7.0).save!(validate: false) }

      it 'keeps the rating away from the specials' do
        expect(create_season(0).work_ratings).to be_empty
      end

      it 'moves the rating to the first season' do
        create_season(0)

        expect(create_season(1).work_ratings.find_by(user: user).score).to eq(7.0)
      end
    end

    context 'when the season is created along with others' do
      before { create(:work_rating, user: user, work: main_work, score: 7.0) }

      it 'leaves the actions to move once every season exists' do
        season = create(:work, work_type: 'serie', parent_work: main_work, season_number: 1,
                               skip_main_work_actions_transfer: true)

        expect(season.work_ratings).to be_empty
      end
    end

    context 'when a second season is created' do
      before do
        create_season(1)
        build(:work_rating, user: user, work: main_work, score: 7.0).save!(validate: false)
        create_season(2)
      end

      it 'leaves the ratings of the main work' do
        expect(main_work.work_ratings.find_by(user: user).score).to eq(7.0)
      end
    end
  end

  describe 'slug of a work renamed from a non-latin title' do
    let(:work) { create(:work, title: '신병 더 무비', slug: nil, tmdb_id: 1_691_865) }

    it 'generates a fallback slug for a non-latin title' do
      expect(work.slug).to eq('work-1691865')
    end

    it 'generates the slug again from a latin title' do
      work.update!(title: 'New Recruit')
      expect(work.slug).to eq('new-recruit')
    end

    it 'keeps a slug chosen with the new title' do
      work.update!(title: 'New Recruit', slug: 'recruit')
      expect(work.slug).to eq('recruit')
    end

    it 'keeps the slug of a title still partly non-latin' do
      work.update!(title: '신병 THE MOVIE')
      expect(work.slug).to eq('work-1691865')
    end

    it 'keeps the slug of a latin title renamed' do
      latin_work = create(:work, title: 'Parasite', slug: 'parasite')
      latin_work.update!(title: 'Parasite (Version noir et blanc)')
      expect(latin_work.slug).to eq('parasite')
    end

    it 'makes the new slug unique' do
      create(:work, title: 'New Recruit', slug: 'new-recruit')
      work.update!(title: 'New Recruit')
      expect(work.slug).to eq('new-recruit-1')
    end
  end

  describe '#tmdb_tv_show?' do
    it 'is true for a main TV show from TMDB' do
      expect(build(:work, work_type: 'anime', tmdb_id: 209_867).tmdb_tv_show?).to be(true)
    end

    it 'is false for a movie' do
      expect(build(:work, work_type: 'movie', tmdb_id: 438_631).tmdb_tv_show?).to be(false)
    end

    it 'is false without TMDB id' do
      expect(build(:work, work_type: 'serie', tmdb_id: nil).tmdb_tv_show?).to be(false)
    end

    it 'is false for a season' do
      expect(build(:work, work_type: 'serie', tmdb_id: 1, parent_work: create(:work)).tmdb_tv_show?).to be(false)
    end
  end

  describe '.tmdb_tv_shows' do
    it 'returns the main TV shows from TMDB only' do
      show = create(:work, work_type: 'serie', tmdb_id: 70_523)
      create(:work, work_type: 'serie', tmdb_id: 1, parent_work: show, season_number: 1)
      create(:work, work_type: 'movie', tmdb_id: 438_631)
      create(:work, work_type: 'serie', tmdb_id: nil)
      expect(described_class.tmdb_tv_shows).to contain_exactly(show)
    end
  end

  describe '#upcoming_release?' do
    it 'is true for an upcoming work' do
      expect(build(:work, status: 'upcoming', release_date: nil)).to be_upcoming_release
    end

    it 'is true for a work released in the future' do
      expect(build(:work, status: 'ongoing', release_date: 1.day.from_now.to_date)).to be_upcoming_release
    end

    it 'is false for a work released today' do
      expect(build(:work, status: 'finished', release_date: Date.current)).not_to be_upcoming_release
    end

    it 'is false for a work without release date nor upcoming status' do
      expect(build(:work, status: 'ongoing', release_date: nil)).not_to be_upcoming_release
    end
  end
end
