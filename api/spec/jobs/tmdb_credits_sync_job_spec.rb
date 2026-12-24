# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TmdbCreditsSyncJob do
  let(:client) { instance_double(ExternalApis::Tmdb::Client) }
  let(:job) { described_class.new }
  let!(:movie) { create(:work, work_type: 'movie', tmdb_id: 10) }
  let!(:serie) { create(:work, work_type: 'serie', tmdb_id: 20) }

  let(:movie_details) do
    {
      'credits' => {
        'cast' => [{ 'id' => 6384, 'name' => 'Keanu Reeves', 'character' => 'Neo', 'order' => 0 }],
        'crew' => [{ 'name' => 'Lana Wachowski', 'job' => 'Director' }]
      },
      'keywords' => { 'keywords' => [{ 'name' => 'dystopia' }] }
    }
  end

  before do
    allow(ExternalApis::Tmdb::Client).to receive(:new).and_return(client)
    allow(client).to receive(:details_with_credits).with(:movie, 10).and_return(movie_details)
    allow(client).to receive(:details_with_credits).with(:tv, 20)
                                                   .and_return({ 'created_by' => [{ 'id' => 1, 'name' => 'Creator' }] })
    allow(job).to receive(:sleep)
  end

  it 'fills the cast of the works' do
    job.perform
    expect(movie.reload.cast_members)
      .to eq([{ 'id' => 6384, 'name' => 'Keanu Reeves', 'original_name' => nil, 'character' => 'Neo', 'photo' => nil }])
  end

  it 'fills the crew of the works' do
    job.perform
    expect(serie.reload.crew_members).to eq([{ 'id' => 1, 'name' => 'Creator', 'original_name' => nil,
                                               'job' => 'creator' }])
  end

  it 'fills the search column of the names' do
    job.perform
    expect(movie.reload.search_people).to eq("keanu reeves\nlana wachowski\nreeves keanu\nwachowski lana")
  end

  it 'fills the keywords of the works' do
    job.perform
    expect(movie.reload.keywords).to eq(['dystopia'])
  end

  it 'marks the works as synced' do
    job.perform
    expect(movie.reload.credits_synced_at).to be_present
  end

  it 'returns the number of synced works' do
    expect(job.perform).to eq(2)
  end

  it 'ignores the seasons, which display the credits of their main work' do
    create(:work, work_type: 'serie', parent_work: serie, season_number: 1)
    expect(job.perform).to eq(2)
  end

  it 'ignores the works without TMDB id' do
    create(:work, work_type: 'movie')
    expect(job.perform).to eq(2)
  end

  context 'when an admin edited the credits' do
    before { movie.update!(credits_edited_at: 1.day.ago, cast_members: [{ 'name' => 'Edited' }]) }

    it 'keeps them' do
      job.perform
      expect(movie.reload.cast_members).to eq([{ 'name' => 'Edited' }])
    end

    it 'still syncs the keywords' do
      job.perform
      expect(movie.reload.keywords).to eq(['dystopia'])
    end
  end

  context 'when an admin edited the keywords' do
    before { movie.update!(keywords_edited_at: 1.day.ago, keywords: ['edited']) }

    it 'keeps them' do
      job.perform
      expect(movie.reload.keywords).to eq(['edited'])
    end

    it 'still syncs the credits' do
      job.perform
      expect(movie.reload.cast_members.first['name']).to eq('Keanu Reeves')
    end
  end

  it 'ignores the works whose credits and keywords were both edited by an admin' do
    movie.update!(credits_edited_at: 1.day.ago, keywords_edited_at: 1.day.ago)
    expect(job.perform).to eq(1)
  end

  it 'ignores the mangas' do
    create(:work, work_type: 'manga', tmdb_id: 30)
    expect(job.perform).to eq(2)
  end

  it 'does not request the finished works already synced' do
    movie.update!(credits_synced_at: 2.months.ago)
    job.perform
    expect(client).not_to have_received(:details_with_credits).with(:movie, 10)
  end

  it 'does not request the ongoing works synced recently' do
    movie.update!(status: 'ongoing', credits_synced_at: 1.day.ago)
    job.perform
    expect(client).not_to have_received(:details_with_credits).with(:movie, 10)
  end

  it 'requests again the ongoing works whose credits are stale' do
    movie.update!(status: 'ongoing', credits_synced_at: 2.months.ago)
    job.perform
    expect(client).to have_received(:details_with_credits).with(:movie, 10)
  end

  it 'syncs the works never synced first' do
    serie.update!(status: 'ongoing', credits_synced_at: 2.months.ago)
    job.perform(limit: 1)
    expect(client).not_to have_received(:details_with_credits).with(:tv, 20)
  end

  it 'only requests the given number of works' do
    expect(job.perform(limit: 1)).to eq(1)
  end

  it 'does not build a TMDB client without work to process' do
    [movie, serie].each { |work| work.update!(credits_synced_at: Time.current) }
    job.perform
    expect(ExternalApis::Tmdb::Client).not_to have_received(:new)
  end

  it 'does not request the English names when every name is readable' do
    job.perform
    expect(client).not_to have_received(:details_with_credits).with(:movie, 10, language: 'en-US')
  end

  context 'when people are named in a non-latin script' do
    before do
      allow(client).to receive(:details_with_credits).with(:tv, 20)
                                                     .and_return({ 'created_by' => [{ 'id' => 1, 'name' => '平野宏樹' }] })
      allow(client).to receive(:details_with_credits).with(:tv, 20, language: 'en-US')
                                                     .and_return({ 'created_by' => [{ 'id' => 1,
                                                                                      'name' => 'Hiroki Hirano' }] })
    end

    it 'stores their English name' do
      job.perform
      expect(serie.reload.crew_members.first['name']).to eq('Hiroki Hirano')
    end
  end

  context 'when TMDB fails' do
    before do
      allow(client).to receive(:details_with_credits).with(:movie, 10)
                                                     .and_raise(ExternalApis::Tmdb::TmdbError, 'Rate limit')
    end

    it 'continues with the other works' do
      expect(job.perform).to eq(1)
    end

    it 'keeps the work pending' do
      job.perform
      expect(movie.reload.credits_synced_at).to be_nil
    end
  end
end
