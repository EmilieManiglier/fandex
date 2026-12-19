# frozen_string_literal: true

module Api
  module V1
    # ListsController handles CRUD operations for user lists
    class ListsController < ApiController
      before_action :require_authentication
      before_action :set_list, only: [:show, :update, :destroy, :add_work, :remove_work, :move_work, :copy_work]

      ALLOWED_VIEWS = ['with_preview', 'with_work_slugs'].freeze

      # GET /api/v1/lists
      def index
        lists = current_user.lists.where.not(slug: List::FAVORITES_SLUG).default_first.to_a
        view = params[:view].presence_in(ALLOWED_VIEWS)&.to_sym || :with_preview

        render json: {
          lists: ListSerializer.render_as_json(lists, view: view, **index_view_options(view, lists.map(&:id)))
        }, status: :ok
      end

      # GET /api/v1/lists/:slug
      def show
        render_list(status: :ok)
      end

      # POST /api/v1/lists
      def create
        list = current_user.lists.build(list_params)

        if list.save
          render json: ListSerializer.render(list), status: :created
        else
          render_validation_errors(list)
        end
      end

      # PATCH/PUT /api/v1/lists/:slug
      def update
        return render json: { errors: ['Cannot modify the favorites list'] }, status: :forbidden if @list.favorites?

        if @list.update(list_params)
          render json: ListSerializer.render(@list), status: :ok
        else
          render_validation_errors(@list)
        end
      end

      # DELETE /api/v1/lists/:slug
      def destroy
        if @list.destroy
          head :no_content
        else
          render json: { errors: @list.errors.full_messages }, status: :unprocessable_content
        end
      end

      # POST /api/v1/lists/:slug/works
      def add_work
        work = listed_work
        list_work = @list.list_works.build(work: work)

        if list_work.save
          render_list(status: :created)
        else
          render json: { errors: list_work.errors.full_messages }, status: :unprocessable_content
        end
      end

      # DELETE /api/v1/lists/:slug/works/:work_slug
      def remove_work
        work = Work.find_by!(slug: params.expect(:work_slug))
        # A season added to a custom list stays removable once it becomes the only season of its main work
        list_work = @list.list_works.find_by(work: work) || @list.list_works.find_by!(work: work.listed_in(@list))

        list_work.destroy
        head :no_content
      end

      # POST /api/v1/lists/:slug/works/:work_slug/move
      # Moves the work to the lists given in list_slugs, and removes it from this list
      def move_work
        transfer_work(keep_in_list: false)
      end

      # POST /api/v1/lists/:slug/works/:work_slug/copy
      # Adds the work to the lists given in list_slugs, and keeps it in this list
      def copy_work
        transfer_work(keep_in_list: true)
      end

      private

      def transfer_work(keep_in_list:)
        work = listed_work
        ListWorkTransfer.new(
          list: @list, work: work, target_slugs: params.expect(list_slugs: []), keep_in_list: keep_in_list
        ).call

        @list.reload
        render_list(status: :ok)
      rescue ListWorkTransfer::Error => e
        render422(e.message)
      end

      # Default lists hold main works only: a season sent to one of them stands for its main work
      def listed_work
        Work.find_by!(slug: params.expect(:work_slug)).listed_in(@list)
      end

      def require_authentication
        render401 unless current_user
      end

      def set_list
        @list = current_user.lists.find_by!(slug: params.expect(:slug))
      end

      def ordered_list_works
        Work.with_serialized_associations
            .joins(:list_works)
            .where(list_works: { list_id: @list.id })
            .order('list_works.created_at DESC')
      end

      # With view=with_work_slugs, only the slugs of the works are returned: the works are then fetched
      # filtered and paginated through GET /api/v1/works?list=:slug
      def render_list(status:)
        return render_list_with_ordered_works(status: status) unless params[:view] == 'with_work_slugs'

        render json: ListSerializer.render_as_json(
          @list, view: :with_work_slugs, work_slugs_by_list: ListWork.work_slugs_by_list([@list.id])
        ), status: status
      end

      def render_list_with_ordered_works(status:)
        render json: ListSerializer.render_as_json(@list).merge(
          works: WorkSerializer.render_as_json(ordered_list_works)
        ), status: status
      end

      def index_view_options(view, list_ids)
        case view
        when :with_work_slugs then { work_slugs_by_list: ListWork.work_slugs_by_list(list_ids) }
        when :with_preview then { preview_works_by_list: ListWork.preview_works_by_list(list_ids) }
        else {}
        end
      end

      # error_details exposes the validation error keys (e.g. taken, blank) so clients can show a precise message
      def render_validation_errors(list)
        render json: { errors: list.errors.full_messages, error_details: list.errors.details },
               status: :unprocessable_content
      end

      def list_params
        params.permit(:name, :description, :is_public)
      end
    end
  end
end
