# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExternalApis::Anilist::Mapper do
  describe '.manga_to_work' do
    subject(:attributes) { described_class.manga_to_work(media) }

    let(:media) do
      {
        'id' => 105_398,
        'title' => { 'romaji' => 'Na Honjaman Level Up', 'english' => 'Solo Leveling', 'native' => '나 혼자만 레벨업' },
        'synonyms' => ['Only I Level Up', 'Solo Leveling'],
        'description' => 'Ten years ago, the Gate appeared.',
        'status' => 'RELEASING',
        'startDate' => { 'year' => 2018, 'month' => 3, 'day' => 4 },
        'chapters' => 201,
        'countryOfOrigin' => 'KR',
        'genres' => ['Action', 'Slice of Life', 'Unknown genre'],
        'averageScore' => 84,
        'coverImage' => { 'extraLarge' => 'https://anilist.test/xl.jpg', 'large' => 'https://anilist.test/l.jpg' },
        'bannerImage' => 'https://anilist.test/banner.jpg',
        'staff' => {
          'edges' => [
            { 'role' => 'Story (Original)',
              'node' => { 'id' => 1, 'name' => { 'full' => 'Chugong', 'native' => '추공' } } },
            { 'role' => 'Art', 'node' => { 'id' => 2, 'name' => { 'full' => 'Jang Sung-Rak', 'native' => nil } } },
            { 'role' => 'Assistant', 'node' => { 'name' => { 'full' => 'Some Assistant' } } }
          ]
        },
        'tags' => [
          { 'name' => 'Dungeon', 'rank' => 80, 'isMediaSpoiler' => false, 'isAdult' => false },
          { 'name' => 'Overpowered', 'rank' => 95, 'isMediaSpoiler' => false, 'isAdult' => false },
          { 'name' => 'Tragedy', 'rank' => 90, 'isMediaSpoiler' => true, 'isAdult' => false },
          { 'name' => 'Nudity', 'rank' => 70, 'isMediaSpoiler' => false, 'isAdult' => true },
          { 'name' => 'Cooking', 'rank' => 20, 'isMediaSpoiler' => false, 'isAdult' => false }
        ]
      }
    end

    it 'maps the authors and artists of the staff as crew' do
      expect(attributes[:crew_members])
        .to eq([{ 'anilist_id' => 1, 'name' => 'Chugong', 'original_name' => '추공', 'job' => 'author' },
                { 'anilist_id' => 2, 'name' => 'Jang Sung-Rak', 'original_name' => nil, 'job' => 'artist' }])
    end

    it 'maps the relevant tags as keywords, most relevant first, without spoilers nor adult ones' do
      expect(attributes[:keywords]).to eq(['Overpowered', 'Dungeon'])
    end

    it 'maps no crew nor keywords when AniList has none' do
      media.except!('staff', 'tags')
      expect(attributes.values_at(:crew_members, :keywords)).to eq([[], []])
    end

    it 'prefers the english title' do
      expect(attributes[:title]).to eq('Solo Leveling')
    end

    it 'keeps the other titles and synonyms as unique alternative titles' do
      expect(attributes[:alternative_titles]).to eq(['Na Honjaman Level Up', '나 혼자만 레벨업', 'Only I Level Up'])
    end

    it 'falls back on the romaji title without english title' do
      media['title']['english'] = nil
      expect(attributes[:title]).to eq('Na Honjaman Level Up')
    end

    it 'maps a korean work to a manhwa' do
      expect(attributes[:work_type]).to eq('manhwa')
    end

    it 'maps a japanese work to a manga' do
      media['countryOfOrigin'] = 'JP'
      expect(attributes[:work_type]).to eq('manga')
    end

    it 'maps the country of origin to the original language' do
      expect(attributes[:original_language]).to eq('ko')
    end

    it 'maps the AniList status' do
      expect(attributes[:status]).to eq('ongoing')
    end

    it 'maps a not yet released work to upcoming' do
      media['status'] = 'NOT_YET_RELEASED'
      expect(attributes[:status]).to eq('upcoming')
    end

    it 'builds the release date from a full start date' do
      expect(attributes[:release_date]).to eq(Date.new(2018, 3, 4))
    end

    it 'ignores a partial start date' do
      media['startDate'] = { 'year' => 2018, 'month' => nil, 'day' => nil }
      expect(attributes[:release_date]).to be_nil
    end

    it 'keeps the release year of a partial start date' do
      media['startDate'] = { 'year' => 2018, 'month' => nil, 'day' => nil }
      expect(attributes[:release_year]).to eq(2018)
    end

    it 'keeps the remote cover URL without downloading it' do
      expect(attributes[:poster]).to eq('https://anilist.test/xl.jpg')
    end

    it 'keeps the remote banner URL' do
      expect(attributes[:banner]).to eq('https://anilist.test/banner.jpg')
    end

    it 'maps the chapter count' do
      expect(attributes[:chapter_count]).to eq(201)
    end

    it 'converts the score out of 100 to a rating out of 10' do
      expect(attributes[:anilist_rating]).to eq(8.4)
    end

    it 'ignores an empty score' do
      media['averageScore'] = nil
      expect(attributes[:anilist_rating]).to be_nil
    end

    it 'translates known genres and keeps unknown ones' do
      expect(attributes[:genre_names]).to eq(['Action', 'Tranche de vie', 'Unknown genre'])
    end

    it 'marks the work as imported from AniList' do
      expect(attributes[:source]).to eq('anilist')
    end

    it 'keeps the AniList id' do
      expect(attributes[:anilist_id]).to eq(105_398)
    end
  end
end
