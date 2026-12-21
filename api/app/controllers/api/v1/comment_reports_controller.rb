# frozen_string_literal: true

module Api
  module V1
    # Reports of a published comment by another user, so that the admins can moderate it.
    class CommentReportsController < ApiController
      before_action :require_authentication

      def create
        report = reported_comment.reports.build(report_params.merge(user: current_user))

        if report.save
          CommentReportMailer.with(report: report).new_report.deliver_later
          render json: CommentReportSerializer.render(report), status: :created
        else
          render json: { errors: report.errors.full_messages }, status: :unprocessable_content
        end
      rescue ActiveRecord::RecordNotUnique
        # Two simultaneous reports of the same user both pass the uniqueness validation
        render json: { errors: ['Comment already reported'] }, status: :unprocessable_content
      end

      private

      def require_authentication
        render401 unless current_user
      end

      # Only a comment the user can read is found: a private note of someone else is not disclosed
      def reported_comment
        work = Work.find_by!(slug: params.expect(:work_id))
        Comment.visible_to(current_user).find_by!(id: params.expect(:comment_id), work: work)
      end

      def report_params
        params.permit(:reason, :message)
      end
    end
  end
end
