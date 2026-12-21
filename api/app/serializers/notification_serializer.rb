# frozen_string_literal: true

# Serializer of a notification of the current user
class NotificationSerializer < ApplicationSerializer
  identifier :id

  fields :kind, :released_on, :created_at

  field :read, &:read?

  field :work do |notification|
    work = notification.work
    {
      slug: work.slug,
      title: work.title,
      work_type: work.work_type,
      poster: notification.poster_url,
      season_number: work.season_number,
      # A season is displayed with the title of its main work
      parent_title: work.parent_work&.title
    }
  end
end
