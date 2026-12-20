# frozen_string_literal: true

# Gives their English title to the TMDB works imported before it was fetched for the works without a readable
# French title, their seasons included. Their slugs are generated again from the new titles.
class TmdbEnglishTitleBackfill < ApplicationService
  def call
    client = ExternalApis::Tmdb::Client.new
    mapper = ExternalApis::Tmdb::Mapper

    Work.where(source: 'tmdb', parent_work_id: nil).where.not(tmdb_id: nil).find_each.count do |work|
      next false if mapper.readable_title?(work.title)

      english_title = fetch_english_title(client, work)
      next false unless mapper.readable_title?(english_title)

      rename(work, english_title)
      true
    end
  end

  private

  def fetch_english_title(client, work)
    title = client.english_title(work.movie? ? :movie : :tv, work.tmdb_id)
    sleep(WorkImporter::TMDB_REQUEST_DELAY)
    title
  rescue ExternalApis::Tmdb::TmdbError, Faraday::Error => e
    Rails.logger.warn "[TmdbEnglishTitleBackfill] English title of #{work.slug} not fetched: #{e.message}"
    nil
  end

  def rename(work, english_title)
    Work.transaction do
      alternative_titles = [work.title, *work.alternative_titles].uniq - [english_title]
      work.update!(title: english_title, alternative_titles: alternative_titles)
      work.seasons.each do |season|
        season.update!(title: ExternalApis::Tmdb::Mapper.season_title(work, season.season_number))
      end
    end
  end
end
