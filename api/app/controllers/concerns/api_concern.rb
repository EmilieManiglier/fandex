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

    after_action :set_csrf_cookie

    def set_csrf_cookie
      cookies['_fandex_csrf_token'] = {
        value: form_authenticity_token,
        expires: 1.day,
        domain: :all,
        same_site: :strict,
        secure: Rails.env.production? || request.ssl?
      }
    end

    def pagy_meta(pagy, optional_keys = [])
      pagy.data_hash(data_keys: [:page, :limit, :next, :previous, :count, *optional_keys].uniq)
    end

    private

    def developing_webhooks
      App::RunIn::DEVELOPMENT && ENV['WEB_BASE_URL'].include?('fandex.fr')
    end
  end
end
