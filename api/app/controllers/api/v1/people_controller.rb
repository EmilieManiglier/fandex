# frozen_string_literal: true

module Api
  module V1
    # Actors and voice actors, known only through the cast of the works (TMDB person id): no people table
    class PeopleController < ApiController
      def show
        person_id = Integer(params[:id], exception: false)
        works = person_id ? Work.where(parent_work_id: nil).with_cast_member(person_id) : Work.none
        # The latest credit gives the current name and photo, whatever the content the user hides
        credit = latest_credit(works, person_id)
        return render404 unless credit

        render json: {
          id: person_id, name: credit['name'], photo: credit['photo'], works: works_with_roles(works, person_id)
        }, status: :ok
      end

      private

      def latest_credit(works, person_id)
        works.order(credits_synced_at: :desc).limit(10).pluck(:cast_members)
             .filter_map { |cast| cast.find { |member| member['id'] == person_id } }
             .max_by { |member| member['photo'] ? 1 : 0 }
      end

      # Latest works first, each with the character the person plays in it
      def works_with_roles(works, person_id)
        visible_works = works.excluding_hidden_content(WorksQuery.hidden_content_for(current_user, params))
                             .with_serialized_associations
                             .order(Work.arel_table[:release_date].desc.nulls_last, :title)

        visible_works.map do |work|
          character = work.cast_members.find { |member| member['id'] == person_id }&.dig('character')
          WorkSerializer.render_as_hash(work).merge(character: character)
        end
      end
    end
  end
end
