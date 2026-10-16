# frozen_string_literal: true

# Service to trigger the TMDB sync GitHub Actions workflow
class TmdbWorkflowDispatch < ApplicationService
  class ConfigurationError < StandardError; end
  class DispatchError < StandardError; end

  WORKFLOW = 'tmdb-sync.yml'

  def initialize(media_types:, full_sync:, pages:, minimum_release_date:)
    super()
    @inputs = {
      media_types: media_types.join(','), full_sync: full_sync.to_s,
      pages: pages.to_s, minimum_release_date: minimum_release_date
    }
  end

  def call
    repository = ENV.fetch('TMDB_SYNC_GITHUB_REPOSITORY', nil)
    token = ENV.fetch('TMDB_SYNC_GITHUB_TOKEN', nil)
    unless repository&.match?(%r{\A[\w.-]+/[\w.-]+\z}) && token.present?
      raise ConfigurationError, 'GitHub Actions TMDB sync is not configured'
    end

    connection = Faraday.new(url: 'https://api.github.com') do |client|
      client.request :json
      client.options.timeout = 15
      client.options.open_timeout = 5
    end
    response = connection.post("/repos/#{repository}/actions/workflows/#{WORKFLOW}/dispatches") do |request|
      request.headers['Authorization'] = "Bearer #{token}"
      request.headers['Accept'] = 'application/vnd.github+json'
      request.headers['X-GitHub-Api-Version'] = '2022-11-28'
      request.body = { ref: ENV.fetch('TMDB_SYNC_GITHUB_REF', 'main'), inputs: @inputs }
    end

    raise DispatchError, "GitHub rejected TMDB sync (HTTP #{response.status})" unless response.status == 204
  rescue Faraday::Error
    raise DispatchError, 'GitHub Actions is unavailable'
  end
end
