# frozen_string_literal: true

namespace :notifications do
  desc 'Notify the users of the releases of the works of their lists, by email for the inactive ones, ' \
       'then delete the expired notifications'
  task releases: :environment do
    results = ReleaseNotificationJob.perform_now

    puts "#{results[:notified]} notification(s) created, #{results[:emailed]} email(s) sent, " \
         "#{results[:purged]} expired notification(s) deleted"
  end
end
