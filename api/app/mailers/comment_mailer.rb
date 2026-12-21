# frozen_string_literal: true

# Notices sent to the author of a comment
class CommentMailer < ApplicationMailer
  # The arguments hold the email of the author and their comment: they must not be logged
  self.delivery_job = PrivateMailDeliveryJob

  # Plain values rather than the comment, which its author may delete before the mail is sent (see Comment#moderate!)
  def moderated
    @username = params[:username]
    @work_title = params[:work_title]
    @work_slug = params[:work_slug]
    @content = params[:content]
    @reason = t("mailer.comment_report.reasons.#{params[:reason]}")
    @comment = params[:comment]

    mail(to: params[:email], subject: t('mailer.comment_moderated.subject', work: @work_title))
  end
end
