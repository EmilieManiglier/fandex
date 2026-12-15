# frozen_string_literal: true

# Links a TMDB movie to the franchise of its TMDB collection, created when missing.
# The collection is only exposed by the movie details endpoint, not by the discover or search results.
class TmdbFranchiseLinker < ApplicationService
  def initialize(work:, client: nil)
    super()
    @work = work
    @client = client
  end

  # @return [Franchise, nil] The franchise of the work, nil if the movie belongs to no collection
  # @raise [ExternalApis::Tmdb::TmdbError, Faraday::Error] When TMDB is unavailable
  def call
    return @work.franchise unless linkable?

    franchise = Franchise.find_or_create_from_tmdb(client.movie_details(@work.tmdb_id)['belongs_to_collection'])
    @work.update!(franchise: franchise) if franchise
    franchise
  end

  private

  # Built only when TMDB is requested: building it requires the TMDB token
  def client
    @client ||= ExternalApis::Tmdb::Client.new
  end

  # A franchise chosen by an admin is never replaced
  def linkable?
    @work.movie? && @work.tmdb_id.present? && @work.franchise_id.blank?
  end
end
