# frozen_string_literal: true

module Api
  module V1
    # WorksController
    class WorksController < ApiController
      SUGGESTIONS_DEFAULT_LIMIT = 10
      SUGGESTIONS_MAX_LIMIT = 15
      SUGGESTIONS_MIN_SEARCH_LENGTH = 2

      before_action :require_admin, only: [:create, :update, :destroy]
      before_action :set_work, only: [:show, :update, :destroy]

      def index
        works = filtered_works

        pagy, works = pagy(works, limit: params[:limit] || 20, page: params[:page] || 1)

        render json: {
          works: WorkSerializer.render_as_json(works),
          meta: pagy_meta(pagy)
        }, status: :ok
      end

      def show
        return render404 unless @work

        render json: WorkSerializer.render(@work, view: :show, current_user: current_user), status: :ok
      end

      # Lightweight search used by the header search bar: ranked by relevance, minimal payload
      def suggestions
        query = SearchQuery.new(params[:search])
        if query.length < SUGGESTIONS_MIN_SEARCH_LENGTH
          return render json: { works: [], meta: { count: 0 } }, status: :ok
        end

        works = Work.where(parent_work_id: nil).search(query)
        works = works.by_work_type(params[:work_type]) if Work.work_types.key?(params[:work_type])
        ranked_works = works.with_attached_poster_image
                            .order_by_search_relevance(query)
                            .order(default_order)
                            .limit(suggestions_limit)

        render json: {
          works: WorkSuggestionSerializer.render_as_json(ranked_works),
          meta: { count: works.count }
        }, status: :ok
      end

      def stats
        counts_by_type = Work.group(:work_type).count

        render json: {
          total: counts_by_type.values.sum,
          by_type: Work.work_types.keys.index_with { |work_type| counts_by_type[work_type] || 0 }
        }, status: :ok
      end

      def create
        work = Work.new(work_create_params)
        work.source = creation_source(work)

        if work.save
          assign_genres(work)
          link_tmdb_franchise_later(work)
          render json: WorkSerializer.render(work, view: :show, current_user: current_user), status: :created
        else
          render json: { errors: work.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        return render404 unless @work

        if @work.update(work_update_params)
          assign_genres(@work)
          render json: WorkSerializer.render(@work.reload, view: :show, current_user: current_user), status: :ok
        else
          render json: { errors: @work.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        return render404 unless @work

        if @work.destroy
          head :no_content
        else
          render json: { errors: @work.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      # Normalized once and shared by the search and relevance scopes
      def search_query
        @search_query ||= SearchQuery.new(work_params[:search])
      end

      def suggestions_limit
        params.fetch(:limit, SUGGESTIONS_DEFAULT_LIMIT).to_i.clamp(1, SUGGESTIONS_MAX_LIMIT)
      end

      def set_work
        @work = Work.includes(:genres, :franchise, parent_work: :franchise).find_by(slug: params[:id])
      end

      def require_admin
        render401 unless current_user&.admin?
      end

      def work_create_params
        params.permit(
          :title,
          :slug,
          :work_type,
          :status,
          :synopsis,
          :release_date,
          :release_year,
          :original_language,
          :tmdb_id,
          :tmdb_rating,
          :anilist_id,
          :anilist_rating,
          :poster,
          :banner,
          :poster_image,
          :banner_image,
          :franchise_id,
          :parent_work_id,
          :season_number,
          :episode_count,
          :chapter_count,
          :custom_genres,
          alternative_titles: []
        )
      end

      # A work prefilled from an external API keeps its source, so the next sync updates it instead of duplicating it
      def creation_source(work)
        return :anilist if work.anilist_id.present?
        return :tmdb if work.tmdb_id.present?

        :manual
      end

      def work_update_params
        work_create_params
      end

      # The TMDB collection requires one more TMDB request: it is fetched in background to keep the creation fast
      def link_tmdb_franchise_later(work)
        return unless work.movie? && work.tmdb_id.present? && work.franchise_id.blank?

        TmdbFranchiseLinkJob.perform_later(work_ids: [work.id])
      end

      def assign_genres(work)
        genre_ids_param = params[:genre_ids]
        genre_ids = Array.wrap(genre_ids_param).compact_blank

        # Handle custom genres (create if not exists)
        if params[:custom_genres].present?
          custom_genre_ids = params.expect(:custom_genres).split(',').map(&:strip).compact_blank.map do |genre_name|
            genre = Genre.find_or_create_by(name: genre_name) do |g|
              g.slug = genre_name.parameterize
            end
            genre.id
          end
          genre_ids = (genre_ids.map(&:to_i) + custom_genre_ids).uniq
        end

        # Keep existing genres unless the request explicitly provided genre_ids/custom_genres
        return if genre_ids_param.nil? && params[:custom_genres].blank?

        work.genre_ids = genre_ids.map(&:to_i)
      end

      def work_params
        normalize_array_params!
        params.permit(
          :work_type,
          :with_poster,
          :with_release_date,
          :with_top_rating,
          :with_synopsis,
          :latest,
          :search,
          :page,
          :limit,
          :format,
          :status,
          :rating,
          :user_rating,
          :sort_by,
          :sort_order,
          genres: [],
          countries: []
        )
      end

      def normalize_array_params!
        [:genres, :countries].each do |key|
          params[key] = Array.wrap(params[key]) if params[key].present?
        end
      end

      def apply_filters(works)
        works = works.by_work_type(work_params[:work_type]) if work_params[:work_type].present?
        works = works.search(search_query) if search_query.present?

        Work::FILTERABLE_ATTRIBUTES.each do |param_key, scope_name|
          works = works.public_send(scope_name, work_params[param_key]) if work_params[param_key].present?
        end

        Work::FILTERABLE_SCOPES.each do |param_key, scope_name|
          works = works.public_send(scope_name) if work_params[param_key].present?
        end

        works
      end

      def filtered_works
        order = default_order
        if work_params[:sort_by].present?
          order = build_sort_order
        elsif work_params[:user_rating].present? && current_user
          direction = work_params[:user_rating] == 'asc' ? :asc : :desc
          order = { work_ratings: { score: direction } }
        elsif work_params[:rating].present?
          direction = work_params[:rating] == 'asc' ? :asc : :desc
          order = { global_rating: direction }
        elsif work_params[:with_top_rating].present?
          order = { global_rating: :desc }
        end

        works = Work.where(parent_work_id: nil).includes(
          :genres,
          :work_genres,
          :poster_image_attachment,
          :banner_image_attachment,
          :rich_text_synopsis
        )
        if work_params[:user_rating].present? && current_user
          works = works.select('works.*, work_ratings.score')
          works = works.joins(:work_ratings).where(work_ratings: { user_id: current_user.id })
        end
        works = works.where.not(global_rating: nil) if work_params[:rating].present?

        apply_sorting(apply_filters(works), order).distinct
      end

      def apply_sorting(works, order)
        works = works.order_by_search_relevance(search_query) if sort_by_search_relevance?
        works.order(order)
      end

      # Relevance takes precedence only when the client did not ask for an explicit sort
      def sort_by_search_relevance?
        search_query.present? &&
          [:sort_by, :user_rating, :rating, :with_top_rating].none? { |key| work_params[key].present? }
      end

      def default_order
        Work.arel_table[:release_date].desc.nulls_last
      end

      def build_sort_order
        allowed_sort_columns = ['title', 'work_type', 'status', 'global_rating', 'release_date']
        column = work_params[:sort_by]
        return default_order unless allowed_sort_columns.include?(column)

        direction = work_params[:sort_order] == 'desc' ? :desc : :asc
        { column => direction }
      end
    end
  end
end
