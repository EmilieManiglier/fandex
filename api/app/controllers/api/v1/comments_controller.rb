# frozen_string_literal: true

module Api
  module V1
    # Controller for a user's comments on a work.
    class CommentsController < ApiController
      before_action :require_authentication
      before_action :set_work
      before_action :set_comment, only: [:update, :destroy]

      def index
        comments = current_user.comments.where(work: @work).order(created_at: :desc)

        render json: CommentSerializer.render_as_json(comments), status: :ok
      end

      def create
        comment = current_user.comments.build(comment_params.merge(work: @work))

        if comment.save
          render json: CommentSerializer.render(comment), status: :created
        else
          render json: { errors: comment.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @comment.update(comment_params)
          render json: CommentSerializer.render(@comment), status: :ok
        else
          render json: { errors: @comment.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        @comment.destroy!
        head :no_content
      end

      private

      def require_authentication
        render401 unless current_user
      end

      def set_work
        @work = Work.find_by!(slug: params.expect(:work_id))
      end

      def set_comment
        @comment = current_user.comments.find_by!(id: params.expect(:id), work: @work)
      end

      def comment_params
        params.permit(:content)
      end
    end
  end
end
