# frozen_string_literal: true

module Api
  module V1
    # Actors and voice actors, known only through the cast of the works (TMDB person id): no people table.
    # Found by the slug of their name ("keanu-reeves"), or by TMDB id for a name without slug ("平野宏樹").
    class PeopleController < ApiController
      include PublicCaching

      DEFAULT_LIMIT = 48
      MAX_LIMIT = 100
      # Matched among all the cast members of the works holding the name: a shorter slug would load them all
      MIN_SLUG_LENGTH = SearchQuery::TRIGRAM_MIN_LENGTH
      # Bounds the cast members loaded for a slug matching many works (a common first or last name)
      MAX_SLUG_CANDIDATES = 500

      def show
        render_public_json(params[:id], limit, page_number) { person }
      end

      private

      # The person with a page of their works, nil when they play in no work of the catalogue
      def person
        person_id = Integer(params[:id], exception: false) || person_id_by_slug(params[:id].to_s)
        works = person_id ? Work.where(parent_work_id: nil).with_cast_member(person_id) : Work.none
        # The latest credit gives the current name and photo, whatever the content the user hides
        credit = latest_credit(works, person_id)
        return unless credit

        page, page_works = pagy(visible_works(works), limit: limit, page: page_number)
        { id: person_id, slug: PersonSlug.for(credit['name']), name: credit['name'], photo: credit['photo'],
          works: with_roles(page_works, person_id), meta: pagy_meta(page) }
      end

      def page_number
        [params[:page].to_i, 1].max
      end

      # Homonyms share a slug: the one with the most works in the catalogue is chosen
      def person_id_by_slug(slug)
        return nil if slug.length < MIN_SLUG_LENGTH

        # Narrowed through the trigram index of the searchable names, which hold the name with spaces
        pattern = "%#{Work.sanitize_sql_like(slug.tr('-', ' '))}%"
        Work.where(parent_work_id: nil).where('works.search_people LIKE ?', pattern)
            .limit(MAX_SLUG_CANDIDATES).pluck(:cast_members).flatten
            .select { |member| PersonSlug.for(member['name']) == slug && member['id'] }
            .map { |member| member['id'] }.tally.max_by { |_id, count| count }&.first
      end

      def latest_credit(works, person_id)
        works.order(Work.arel_table[:credits_synced_at].desc.nulls_last).limit(10).pluck(:cast_members)
             .filter_map { |cast| cast.find { |member| member['id'] == person_id } }
             .max_by { |member| member['photo'] ? 1 : 0 }
      end

      # Latest works first, without the content the user hides
      def visible_works(works)
        works.excluding_hidden_content(WorksQuery.hidden_content_for(current_user, params))
             .with_serialized_associations
             .order(Work.arel_table[:release_date].desc.nulls_last, :title)
      end

      def limit
        params[:limit].present? ? params[:limit].to_i.clamp(1, MAX_LIMIT) : DEFAULT_LIMIT
      end

      # Each work with the character the person plays in it, and its "Vu" / "À voir" status for the user
      def with_roles(works, person_id)
        status_work_ids = List.status_work_ids_for(user: current_user, works: works)
        works.map do |work|
          character = work.cast_members.find { |member| member['id'] == person_id }&.dig('character')
          WorkSerializer.render_as_hash(work, status_work_ids: status_work_ids).merge(character: character)
        end
      end
    end
  end
end
