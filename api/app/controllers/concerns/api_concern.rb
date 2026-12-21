# frozen_string_literal: true

# Api common methods/helpers
module ApiConcern
  extend ActiveSupport::Concern

  included do
    include ActionController::RequestForgeryProtection
    include ActionController::Cookies
    include ActionController::MimeResponds
    include ActiveStorage::SetCurrent
    include JsonErrors
    include Pagy::Method

    respond_to :json

    protect_from_forgery with: :exception, prepend: true, unless: -> { developing_webhooks }

    before_action :track_user_visit
    after_action :set_csrf_cookie

    def set_csrf_cookie
      cookies['_fandex_csrf_token'] = {
        value: form_authenticity_token,
        expires: 1.day,
        domain: Rails.configuration.x.cookie_domain,
        same_site: :strict,
        secure: Rails.env.production? || request.ssl?
      }
    end

    private

    def valid_request_origin?
      return true if request.origin.nil?

      # Allow requests from the API's own origin and the web app's origin (if defined)
      allowed_origins = [request.base_url, ENV.fetch('WEB_BASE_URL', nil)].compact
      allowed_origins.include?(request.origin)
    end

    def developing_webhooks
      App::RunIn::DEVELOPMENT && ENV['WEB_BASE_URL'].include?('fandex.fr')
    end
  end

  def pagy_meta(pagy, optional_keys = [])
    pagy.data_hash(data_keys: [:page, :limit, :next, :previous, :count, *optional_keys].uniq)
  end

  private

  # Tells the release notifications whether the user is still around (see ReleaseNotifier)
  def track_user_visit
    current_user&.track_visit!
  end
end
