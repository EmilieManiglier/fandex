# frozen_string_literal: true

# ApplicationHelper
module ApplicationHelper
  include Rails.application.routes.url_helpers

  def attachment_url(attachment, options = {})
    attachment.url(**options) if attachment.present? && attachment.attached?
  end

  def api_url(route_name, args)
    public_send(:"#{route_name}_url", args)
  end

  def front_url(path = '')
    "#{ENV.fetch('WEB_BASE_URL')}/#{path}"
  end

  # The back office is served by the API, whose host differs from the front app one in production
  def back_office_url_options
    base_url = ENV['API_BASE_URL'].presence || ENV['RENDER_EXTERNAL_URL'].presence
    return { host: base_url } if base_url

    ActionMailer::Base.default_url_options.presence || Rails.application.routes.default_url_options
  end

  private

  # Fix error with RSpec when include url helper is used
  def default_url_options
    {}
  end
end
