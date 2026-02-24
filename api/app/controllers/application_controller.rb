# frozen_string_literal: true

# Main app
class ApplicationController < ActionController::Base
  before_action :authenticate_user!

  def authenticate_admin!
    redirect_to ENV.fetch('WEB_BASE_URL'), status: :forbidden unless current_user.present? && current_user.admin?
  end
end
