# frozen_string_literal: true

# Devise mailer
class DeviseMailer < Devise::Mailer
  include MailerConcern
end
