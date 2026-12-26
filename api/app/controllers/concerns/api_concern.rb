# frozen_string_literal: true

# Api common methods/helpers
module ApiConcern
  extend ActiveSupport::Concern

  included do
    include ActionController::RequestForgeryProtection
    include ActionController::Cookies
    include Devise::Controllers::Rememberable
    include ActionController::MimeResponds
    include ActiveStorage::SetCurrent
    include JsonErrors
    include Pagy::Method

    respond_to :json

    protect_from_forgery with: :exception, prepend: true, unless: -> { developing_webhooks }

    before_action :track_user_visit
    before_action :refresh_remember_me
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

  # Devise only renews the remember cookie when it signs the user back in, once the session has expired:
  # a user visiting every day would keep their session and lose the cookie after Devise.remember_for anyway.
  # Renewed at most once a day, so that every response does not send it again
  def refresh_remember_me
    return unless current_user && remember_me_is_active?(current_user)

    generated_at = Time.zone.at(cookies.signed[remember_key(current_user, Devise::Mapping.find_scope!(current_user))].last.to_f)
    remember_me(current_user) if generated_at.before?(1.day.ago)
  end

  # Tells the release notifications whether the user is still around (see ReleaseNotifier)
  def track_user_visit
    current_user&.track_visit!
  end
end
