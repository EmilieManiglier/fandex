# frozen_string_literal: true

module Api
  module V1
    # Controller for the comments on a work: the published ones are read by anyone,
    # the private ones only by their author.
    class CommentsController < ApiController
      before_action :require_authentication, except: :index
      before_action :set_work
      before_action :set_comment, only: [:update, :destroy]

      DEFAULT_LIMIT = 10
      MAX_LIMIT = 50

      def index
        comments = Comment.visible_to(current_user).where(work: @work)
        # The id breaks the ties, so that a comment is never repeated or skipped between two pages
        comments = after_cursor(comments).includes(user: { avatar_image_attachment: :blob })
                                         .order(created_at: :desc, id: :desc)
        pagy, comments = pagy(comments, limit: index_limit, page: [params[:page].to_i, 1].max)

        render json: { comments: render_comments(comments), meta: pagy_meta(pagy) }, status: :ok
      end

      def create
        comment = current_user.comments.build(comment_params.merge(work: @work))

        if comment.save
          render json: render_comments(comment), status: :created
        else
          render json: { errors: comment.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @comment.update(comment_params)
          render json: render_comments(@comment), status: :ok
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

      # With before (the id of the last comment already loaded), only the older comments are listed: unlike a page
      # number, the cursor does not shift when a comment is added or deleted in between
      def after_cursor(comments)
        return comments if params[:before].blank?

        cursor = comments.find(params.expect(:before))
        comments.where('(comments.created_at, comments.id) < (?, ?)', cursor.created_at, cursor.id)
      end

      def render_comments(comments)
        CommentSerializer.render_as_hash(comments, current_user: current_user)
      end

      def index_limit
        return DEFAULT_LIMIT if params[:limit].blank?

        params[:limit].to_i.clamp(1, MAX_LIMIT)
      end

      def comment_params
        params.permit(:content, :visibility, :spoiler)
      end
    end
  end
end
