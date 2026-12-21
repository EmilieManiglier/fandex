# frozen_string_literal: true

# Releases of the works listed by a user, sent when they have not visited the site for a while
class ReleaseMailer < ApplicationMailer
  include ReleaseMailerHelper

  helper ReleaseMailerHelper

  # @param user [User]
  # @param notifications [Array<Notification>] Release notifications, with their work loaded
  def releases(user, notifications)
    @user = user
    @notifications = notifications

    mail(to: user.email, subject: subject_for(notifications))
  end

  private

  def subject_for(notifications)
    return t('mailer.releases.subject.other', count: notifications.size) if notifications.size > 1

    t('mailer.releases.subject.one', work: release_title(notifications.first.work))
  end
end
