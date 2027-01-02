# frozen_string_literal: true

module Api
  module V1
    # WorksController
    class WorksController < ApiController
      include PublicCaching

      SUGGESTIONS_DEFAULT_LIMIT = 10
      SUGGESTIONS_MAX_LIMIT = 15
      SUGGESTIONS_MIN_SEARCH_LENGTH = 2
      INDEX_DEFAULT_LIMIT = 20
      # Keeps a page cheap to serialize: the catalogue asks for 60 works
      INDEX_MAX_LIMIT = 100
      # Attributes an admin can set when creating or updating a work
      WORK_ATTRIBUTES = [
        :title, :slug, :work_type, :status, :synopsis, :release_date, :release_year, :original_language,
        :tmdb_id, :tmdb_rating, :anilist_id, :anilist_rating, :poster, :banner, :poster_image, :banner_image,
        :franchise_id, :parent_work_id, :season_number, :episode_count, :chapter_count, :unit_count_updated_on,
        :custom_genres, :runtime
      ].freeze

      before_action :require_admin, only: [:create, :update, :destroy]
      before_action :set_work, only: [:update, :destroy]
      before_action :set_list, only: [:index, :facets, :keywords]

      def index
        render_public_json(catalogue_cache_key, index_limit, page_number, cache: !free_text_search?) do
          pagy, works = pagy(works_query.results, limit: index_limit, page: page_number)

          {
            works: WorkSerializer.render_as_json(
              works,
              next_seasons: WorkProgress.next_seasons_for(user: current_user, works: works),
              status_work_ids: List.status_work_ids_for(user: current_user, works: works)
            ),
            meta: pagy_meta(pagy)
          }
        end
      end

      def show
        render_public_json(params[:id]) do
          work = find_work
          WorkSerializer.render_show(work, current_user: current_user) if work
        end
      end

      # Lightweight search used by the header search bar: ranked by relevance, minimal payload
      def suggestions
        query = SearchQuery.new(params[:search])
        if query.length < SUGGESTIONS_MIN_SEARCH_LENGTH
          return render json: { works: [], meta: { count: 0 } }, status: :ok
        end

        works = Work.where(parent_work_id: nil)
                    .excluding_hidden_content(WorksQuery.hidden_content_for(current_user, params))
                    .search(query)
        works = works.by_work_type(params[:work_type]) if Work.work_types.key?(params[:work_type])
        ranked_works = works.with_attached_poster_image
                            .order_by_search_relevance(query)
                            .order(WorksQuery.default_order)
                            .limit(suggestions_limit)

        status_work_ids = List.status_work_ids_for(user: current_user, works: ranked_works)
        render json: {
          works: WorkSuggestionSerializer.render_as_json(ranked_works, query: query, status_work_ids: status_work_ids),
          meta: { count: works.count }
        }, status: :ok
      end

      # Counts used by the catalogue filters: per option, total, and the filter to remove when nothing matches
      def facets
        render_public_json(catalogue_cache_key, cache: !free_text_search?) { WorkFacets.new(works_query).call }
      end

      # Keywords offered by the keywords filter: the most used ones matching the term, among the works matching
      # the other filters, along with the selected ones
      def keywords
        render_public_json(catalogue_cache_key, params[:term], cache: !free_text_search?) do
          WorkKeywordOptions.new(works_query, term: params[:term]).call
        end
      end

      # Original languages of the catalogue works, offered by the languages filter
      def languages
        render_public_json do
          Work.where(parent_work_id: nil)
              .where.not(original_language: [nil, ''])
              .distinct
              .order(:original_language)
              .pluck(:original_language)
        end
      end

      def stats
        counts_by_type = Work.group(:work_type).count

        render json: {
          total: counts_by_type.values.sum,
          by_type: Work.work_types.keys.index_with { |work_type| counts_by_type[work_type] || 0 }
        }, status: :ok
      end

      def create
        work = Work.new(work_attributes)
        work.source = creation_source(work)
        protect_manual_edits(work)

        if work.save
          assign_genres(work)
          link_tmdb_franchise_later(work)
          import_tmdb_seasons_later(work)
          add_tmdb_romaji_titles_later(work)
          render json: WorkSerializer.render_show(work, current_user: current_user), status: :created
        else
          render json: { errors: work.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        return render404 unless @work

        @work.assign_attributes(work_attributes)
        protect_manual_edits(@work)

        if @work.save
          assign_genres(@work)
          if @work.saved_change_to_tmdb_id?
            import_tmdb_seasons_later(@work)
            add_tmdb_romaji_titles_later(@work)
          end
          render json: WorkSerializer.render_show(@work.reload, current_user: current_user), status: :ok
        else
          render json: { errors: @work.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        return render404 unless @work

        destroyed = Work.transaction do
          ExcludedWork.exclude!(@work) if exclude_from_import?
          @work.destroy || raise(ActiveRecord::Rollback)
        end

        if destroyed
          head :no_content
        else
          render json: { errors: @work.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def exclude_from_import?
        ActiveModel::Type::Boolean.new.cast(params[:exclude_from_import])
      end

      def works_query
        WorksQuery.new(work_params, user: current_user, list: @list)
      end

      # Given a list of the current user, the works and facets are restricted to that list
      def set_list
        return if params[:list].blank?
        return render401 unless current_user

        @list = current_user.lists.find_by!(slug: params.expect(:list))
      end

      # Filters of the catalogue, without the pagination given apart once normalized
      def catalogue_cache_key
        work_params.to_h.except('page', 'limit')
      end

      # A free text search is hardly ever sent twice: its responses are not cached
      def free_text_search?
        params[:search].present?
      end

      def page_number
        [params[:page].to_i, 1].max
      end

      def index_limit
        params.fetch(:limit, INDEX_DEFAULT_LIMIT).to_i.clamp(1, INDEX_MAX_LIMIT)
      end

      def suggestions_limit
        params.fetch(:limit, SUGGESTIONS_DEFAULT_LIMIT).to_i.clamp(1, SUGGESTIONS_MAX_LIMIT)
      end

      def set_work
        @work = find_work
      end

      def find_work
        Work.includes(:genres, :franchise, parent_work: :franchise).find_by(slug: params[:id])
      end

      def require_admin
        render401 unless current_user&.admin?
      end

      def work_create_params
        params.permit(*WORK_ATTRIBUTES, alternative_titles: [])
      end

      # A work prefilled from an external API keeps its source, so the next sync updates it instead of duplicating it
      def creation_source(work)
        return :anilist if work.anilist_id.present?
        return :tmdb if work.tmdb_id.present?

        :manual
      end

      # The admin form always sends the date of the count: the model keeps it rather than moving it to today
      def work_attributes
        work_create_params.merge(unit_count_date_given: params.key?(:unit_count_updated_on))
                          .merge(credits_attributes)
      end

      # Left out when not sent (or unreadable), so that the cast, crew and keywords are kept as is
      def credits_attributes
        { cast_members: WorkCreditsInput.cast(params[:cast_members]),
          crew_members: WorkCreditsInput.crew(params[:crew_members]),
          keywords: WorkCreditsInput.keywords(params[:keywords]) }.compact
      end

      # What an admin enters is kept by the next syncs: a runtime set by hand is never requested again, and edited
      # credits and keywords are no longer synced (see TmdbCreditsSyncJob and WorkImporter)
      def protect_manual_edits(work)
        work.runtime_synced_at = Time.current if work.runtime_changed?
        work.credits_edited_at = Time.current if work.cast_members_changed? || work.crew_members_changed?
        work.keywords_edited_at = Time.current if work.keywords_changed?
      end

      # The TMDB collection requires one more TMDB request: it is fetched in background to keep the creation fast
      def link_tmdb_franchise_later(work)
        return unless work.movie? && work.tmdb_id.present? && work.franchise_id.blank?

        TmdbFranchiseLinkJob.perform_later(work_ids: [work.id])
      end

      # The seasons require one more TMDB request: they are imported in background to keep the creation fast
      def import_tmdb_seasons_later(work)
        TmdbSeasonsImportJob.perform_later(work_id: work.id) if work.tmdb_tv_show?
      end

      # The romaji titles require one more TMDB request: they are added in background to keep the creation fast
      def add_tmdb_romaji_titles_later(work)
        TmdbRomajiTitlesJob.perform_later(work_id: work.id) if TmdbRomajiTitles.japanese?(work)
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
          :min_rating,
          :year_from,
          :year_to,
          :hide_listed,
          :all_content,
          work_type: [], genres: [], countries: [], keywords: []
        )
      end

      def normalize_array_params!
        [:work_type, :genres, :countries, :keywords].each do |key|
          params[key] = Array.wrap(params[key]) if params[key].present?
        end
      end
    end
  end
end
