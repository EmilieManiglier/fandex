# frozen_string_literal: true

# Helpers of the release emails
module ReleaseMailerHelper
  # A season is named after its main work, e.g. "The Bear - Saison 3"
  def release_title(work)
    return work.title unless work.parent_work

    t('mailer.releases.season_title', work: work.parent_work.title, number: work.season_number)
  end

  # Web URLs only: the poster of a work created by hand is a free string, never put as is in the email
  def release_poster_url(notification)
    url = notification.poster_url
    url if url.present? && URI.parse(url).is_a?(URI::HTTP)
  rescue URI::InvalidURIError
    nil
  end

  def release_details(notification)
    work_type = t("data_export.work_types.#{notification.work.work_type}")
    "#{work_type} · #{t('mailer.releases.released_on', date: l(notification.released_on, format: :long).strip)}"
  end
end
