# frozen_string_literal: true

# Alerts the Fandex contact mailbox when a published comment is reported
class CommentReportMailer < ApplicationMailer
  # The comment and the message of the report are written by users: they must not be logged
  self.delivery_job = PrivateMailDeliveryJob

  def new_report
    @report = params[:report]
    @comment = @report.comment
    @reason = t("mailer.comment_report.reasons.#{@report.reason}")
    @details = details
    @comment_text = @comment.plain_content

    mail(
      to: MailerHelper.contact_email,
      subject: t('mailer.comment_report.subject', reason: @reason, work: @comment.work.title)
    )
  end

  private

  # Label and value of each information displayed above the comment
  def details
    [
      [t('mailer.comment_report.reason'), @reason],
      [t('mailer.comment_report.work'), @comment.work.title],
      [t('mailer.comment_report.author'), @comment.user.username],
      [t('mailer.comment_report.reporter'), @report.user.username],
      [t('mailer.comment_report.reports_count'), @comment.reports.pending.count]
    ]
  end
end
