# frozen_string_literal: true

# Preview all release emails at http://localhost:3000/rails/mailers/release
class ReleasePreview < ActionMailer::Preview
  def releases_email
    user = User.first
    notifications = Work.where.not(release_date: nil).limit(3).map do |work|
      Notification.new(user: user, work: work, released_on: work.release_date)
    end

    ReleaseMailer.releases(user, notifications)
  end
end
