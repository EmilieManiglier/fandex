# frozen_string_literal: true

# Api common methods/helpers
module MailerConcern
  extend ActiveSupport::Concern

  included do
    include MailerHelper

    helper ApplicationHelper
    layout 'mailer'

    after_action -> { default_from(mail) }
    after_action -> { prefix_mail_title_with_app_env(mail) }
  end
end
