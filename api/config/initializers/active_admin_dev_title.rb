# frozen_string_literal: true

# Prefixes the back office browser tab title with [DEV] in development to tell environments apart
module ActiveAdminDevTitle
  def html_head_site_title(separator: '-')
    safe_join(['[DEV]', super], ' ')
  end
end

if App::RunIn::DEVELOPMENT
  Rails.application.config.to_prepare { ActiveAdmin::LayoutHelper.prepend(ActiveAdminDevTitle) }
end
