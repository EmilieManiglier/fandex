# frozen_string_literal: true

# Api common methods/helpers
module MailerConcern
  extend ActiveSupport::Concern

  included do
    include MailerHelper

    helper ApplicationHelper
    layout 'mailer'

    # Replies to no-reply emails land in the contact mailbox, unless a mailer sets its own reply_to
    default reply_to: -> { MailerHelper.contact_email }

    after_action -> { default_from(mail) }
    after_action -> { prefix_mail_title_with_app_env(mail) }
  end
end
