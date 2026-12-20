# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::ListsController do
  describe 'authentication' do
    describe 'GET /api/v1/lists' do
      it 'returns unauthorized when not authenticated' do
        get '/api/v1/lists'
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    describe 'GET /api/v1/lists' do
      let!(:custom_list) { create(:list, user: user, name: 'Custom List') }

      before do
        get '/api/v1/lists'
      end

      it_behaves_like 'successful status'
      it_behaves_like 'json content type'

      it 'returns user lists excluding favorites' do
        slugs = json_response['lists'].pluck('slug')
        expect(slugs).to include(custom_list.slug)
      end

      it 'does not include the favorites list' do
        slugs = json_response['lists'].pluck('slug')
        expect(slugs).not_to include('favorites')
      end

      it 'includes the to watch and watched default lists first' do
        slugs = json_response['lists'].pluck('slug')
        expect(slugs).to eq(['to-watch', 'watched', custom_list.slug])
      end

      it 'does not include work_slugs by default' do
        expect(json_response['lists'].first).not_to have_key('work_slugs')
      end

      it 'exposes the exclusive list of the default lists' do
        expect(json_response['lists'].first['exclusive_list_slug']).to eq('watched')
      end

      it 'tells whether a default list kept its default name' do
        expect(json_response['lists'].first['has_default_name']).to be true
      end
    end

    describe 'GET /api/v1/lists (works preview)' do
      let!(:custom_list) { create(:list, user: user, name: 'Custom List') }
      let!(:works) { create_list(:work, 4) }
      let(:previewed_list) { json_response['lists'].find { |list| list['slug'] == custom_list.slug } }

      before do
        works.each_with_index do |work, index|
          create(:list_work, list: custom_list, work: work, created_at: index.days.ago)
        end
        get '/api/v1/lists'
      end

      it 'returns the latest works added to each list' do
        expect(previewed_list['works'].pluck('slug')).to eq(works.first(3).map(&:slug))
      end

      it 'keeps the total works count' do
        expect(previewed_list['works_count']).to eq(4)
      end

      it 'returns an empty preview for empty lists' do
        expect(json_response['lists'].first['works']).to eq([])
      end
    end

    describe 'GET /api/v1/lists?view=with_work_slugs' do
      let!(:custom_list) { create(:list, user: user, name: 'Custom List') }
      let!(:work) { create(:work) }

      before do
        custom_list.works << work
        get '/api/v1/lists', params: { view: 'with_work_slugs' }
      end

      it_behaves_like 'successful status'
      it_behaves_like 'json content type'

      it 'returns the works slugs for each list' do
        list = json_response['lists'].find { |l| l['slug'] == custom_list.slug }
        expect(list['work_slugs']).to eq([work.slug])
      end
    end

    describe 'GET /api/v1/lists?view=<invalid>' do
      before do
        create(:list, user: user, name: 'Custom List')
        get '/api/v1/lists', params: { view: 'not_a_real_view' }
      end

      it_behaves_like 'successful status'
      it_behaves_like 'json content type'

      it 'falls back to the preview view' do
        expect(json_response['lists'].first).to have_key('works')
      end
    end

    describe 'GET /api/v1/lists/:slug' do
      let!(:list) { create(:list, user: user) }
      let!(:work) { create(:work) }

      before do
        list.works << work
        get "/api/v1/lists/#{list.slug}"
      end

      it_behaves_like 'successful status'
      it_behaves_like 'json content type'

      it 'returns the list' do
        expect(json_response['slug']).to eq(list.slug)
      end

      it 'returns the number of works' do
        expect(json_response['works'].length).to eq(1)
      end

      it 'returns the works' do
        expect(json_response['works'].first['slug']).to eq(work.slug)
      end

      context 'with the work slugs view' do
        before { get "/api/v1/lists/#{list.slug}", params: { view: 'with_work_slugs' } }

        it 'returns the slugs of the works' do
          expect(json_response['work_slugs']).to eq([work.slug])
        end

        it 'returns the number of works' do
          expect(json_response['works_count']).to eq(1)
        end

        it 'does not return the works' do
          expect(json_response).not_to have_key('works')
        end
      end

      context 'when list does not exist' do
        before { get '/api/v1/lists/non-existent' }

        it_behaves_like 'not_found status'
      end

      context 'when list belongs to another user' do
        let(:other_user) { create(:user) }
        let(:other_list) { create(:list, user: other_user) }

        before { get "/api/v1/lists/#{other_list.slug}" }

        it_behaves_like 'not_found status'
      end
    end

    describe 'POST /api/v1/lists' do
      context 'with valid params' do
        before do
          post '/api/v1/lists', params: { name: 'New List', is_public: true }
        end

        it_behaves_like 'created status'

        it 'creates a new list' do
          expect(user.lists.custom.count).to eq(1)
        end

        it 'returns the created list name' do
          expect(json_response['name']).to eq('New List')
        end

        it 'returns the created list visibility' do
          expect(json_response['is_public']).to be true
        end
      end

      context 'with invalid params' do
        before do
          post '/api/v1/lists', params: { name: '' }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns errors' do
          expect(json_response['errors']).to include('Name doit être rempli(e)')
        end
      end

      context 'with a name longer than 70 characters' do
        before do
          post '/api/v1/lists', params: { name: 'a' * 71 }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns a too long error key' do
          expect(json_response['error_details']['name']).to include(hash_including('error' => 'too_long'))
        end
      end

      context 'when trying to create a list with the name of a default list' do
        before do
          post '/api/v1/lists', params: { name: 'Vu' }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns an error' do
          expect(json_response['errors']).to include('Name est déjà utilisé par une autre de vos listes')
        end

        it 'returns the error key' do
          expect(json_response['error_details']['name']).to include({ 'error' => 'taken', 'value' => 'Vu' })
        end
      end

      context 'when trying to create a list with the favorites list name' do
        before do
          post '/api/v1/lists', params: { name: 'favoris' }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns the reserved error key' do
          expect(json_response['error_details']['name']).to eq([{ 'error' => 'reserved' }])
        end
      end

      context 'when trying to create a list with a name producing no slug' do
        before do
          post '/api/v1/lists', params: { name: '🎬' }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns a blank slug error key' do
          expect(json_response['error_details']['slug']).to include({ 'error' => 'blank' })
        end
      end

      context 'when trying to create a list with favorites slug' do
        before do
          post '/api/v1/lists', params: { name: 'Favorites' }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns an error' do
          expect(json_response['errors']).to include('Slug is reserved for the default favorites list')
        end
      end
    end

    describe 'PATCH /api/v1/lists/:slug' do
      let!(:list) { create(:list, user: user, name: 'Old Name') }
      let!(:favorites_list) { user.favorites_list }

      context 'with valid params' do
        before do
          patch "/api/v1/lists/#{list.slug}", params: { name: 'New Name' }
        end

        it_behaves_like 'successful status'

        it 'updates the list' do
          expect(list.reload.name).to eq('New Name')
        end
      end

      context 'when renaming a list with the name of another list' do
        before do
          patch "/api/v1/lists/#{list.slug}", params: { name: 'À voir' }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'does not rename the list' do
          expect(list.reload.name).to eq('Old Name')
        end
      end

      context 'when updating favorites list' do
        before do
          patch "/api/v1/lists/#{favorites_list.slug}", params: { name: 'New Favorites' }
        end

        it_behaves_like 'forbidden status'

        it 'returns an error' do
          expect(json_response['errors']).to include('Cannot modify the favorites list')
        end
      end

      context 'when renaming the watched default list' do
        before do
          patch '/api/v1/lists/watched', params: { name: 'Déjà vus' }
        end

        it_behaves_like 'successful status'

        it 'renames the list' do
          expect(user.lists.find_by(slug: 'watched').name).to eq('Déjà vus')
        end

        it 'keeps the slug' do
          expect(json_response['slug']).to eq('watched')
        end
      end
    end

    describe 'DELETE /api/v1/lists/:slug' do
      let!(:favorites_list) { user.favorites_list }

      context 'with a custom list' do
        let!(:list) { create(:list, user: user) }

        before { delete "/api/v1/lists/#{list.slug}" }

        it_behaves_like 'no_content status'

        it 'deletes the list' do
          expect(List.find_by(id: list.id)).to be_nil
        end
      end

      context 'when deleting favorites list' do
        before { delete "/api/v1/lists/#{favorites_list.slug}" }

        it_behaves_like 'unprocessable_entity status'

        it 'returns an error' do
          expect(json_response['errors']).to include('Cannot delete a default list')
        end

        it 'does not delete the list' do
          expect(user.favorites_list).to be_present
        end
      end

      context 'when deleting the to watch default list' do
        before { delete '/api/v1/lists/to-watch' }

        it_behaves_like 'unprocessable_entity status'

        it 'does not delete the list' do
          expect(user.lists.exists?(slug: 'to-watch')).to be true
        end
      end

      context 'when deleting the watched default list' do
        before { delete '/api/v1/lists/watched' }

        it_behaves_like 'unprocessable_entity status'

        it 'does not delete the list' do
          expect(user.lists.exists?(slug: 'watched')).to be true
        end
      end
    end

    describe 'POST /api/v1/lists/:slug/works' do
      let!(:list) { create(:list, user: user) }
      let!(:work) { create(:work) }

      context 'when adding a work to a list' do
        before do
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: work.slug }
        end

        it_behaves_like 'created status'

        it 'adds the work to the list' do
          expect(list.works).to include(work)
        end

        it 'returns the list with works' do
          expect(json_response['works'].length).to eq(1)
        end
      end

      context 'when the list already holds several works' do
        let(:rich_text_queries) do
          queries = []
          callback = lambda { |*, payload|
            queries << payload[:sql] if payload[:sql].include?('FROM "action_text_rich_texts"')
          }
          ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') do
            post "/api/v1/lists/#{list.slug}/works", params: { work_slug: work.slug }
          end
          queries
        end

        before { list.works << create_list(:work, 3) }

        it 'preloads the synopses in a single query' do
          expect(rich_text_queries.size).to eq(1)
        end
      end

      context 'when adding a work with the work slugs view' do
        before do
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: work.slug, view: 'with_work_slugs' }
        end

        it 'returns the slugs of the works' do
          expect(json_response['work_slugs']).to eq([work.slug])
        end

        it 'does not return the works' do
          expect(json_response).not_to have_key('works')
        end
      end

      context 'when adding a work to the watched default list' do
        before do
          post '/api/v1/lists/watched/works', params: { work_slug: work.slug }
        end

        it_behaves_like 'created status'

        it 'adds the work to the list' do
          expect(user.lists.find_by(slug: 'watched').works).to include(work)
        end
      end

      context 'when adding a work to watched while it is in to watch' do
        before do
          user.lists.find_by(slug: 'to-watch').works << work
          post '/api/v1/lists/watched/works', params: { work_slug: work.slug }
        end

        it_behaves_like 'created status'

        it 'removes the work from to watch' do
          expect(user.lists.find_by(slug: 'to-watch').works).not_to include(work)
        end
      end

      context 'when work is already in the list' do
        before do
          list.works << work
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: work.slug }
        end

        it_behaves_like 'unprocessable_entity status'

        it 'returns an error' do
          expect(json_response['errors']).to include('Work is already in this list')
        end
      end

      context 'when work does not exist' do
        before do
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: 'non-existent' }
        end

        it_behaves_like 'not_found status'
      end

      context 'when adding a season to a custom list' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: season.slug }
        end

        it_behaves_like 'created status'

        it 'adds the season' do
          expect(list.works).to contain_exactly(season)
        end
      end

      context 'when adding a season to a default list' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
          post '/api/v1/lists/favorites/works', params: { work_slug: season.slug }
        end

        it_behaves_like 'created status'

        it 'adds its main work instead' do
          expect(user.favorites_list.works).to contain_exactly(main_work)
        end
      end

      context 'when adding the only season of a main work' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: season.slug }
        end

        it 'adds its main work instead' do
          expect(list.works).to contain_exactly(main_work)
        end
      end

      context 'when adding a season to a list holding its main work' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
          list.works << main_work
          post "/api/v1/lists/#{list.slug}/works", params: { work_slug: season.slug }
        end

        it_behaves_like 'unprocessable_entity status'
      end
    end

    describe 'DELETE /api/v1/lists/:slug/works/:work_slug' do
      let!(:list) { create(:list, user: user) }
      let!(:work) { create(:work) }

      context 'when removing a work from a list' do
        before do
          list.works << work
          delete "/api/v1/lists/#{list.slug}/works/#{work.slug}"
        end

        it_behaves_like 'no_content status'

        it 'removes the work from the list' do
          expect(list.reload.works).not_to include(work)
        end
      end

      context 'when work is not in the list' do
        before do
          delete "/api/v1/lists/#{list.slug}/works/#{work.slug}"
        end

        it_behaves_like 'not_found status'
      end

      context 'when removing a season from a custom list' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
          list.works << season
          delete "/api/v1/lists/#{list.slug}/works/#{season.slug}"
        end

        it_behaves_like 'no_content status'

        it 'removes the season' do
          expect(list.reload.works).to be_empty
        end
      end

      context 'when removing a season that became the only one of its main work' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          second_season = create(:work, work_type: 'serie', parent_work: main_work, season_number: 2)
          list.works << season
          second_season.destroy!
          delete "/api/v1/lists/#{list.slug}/works/#{season.slug}"
        end

        it 'removes the season' do
          expect(list.reload.works).to be_empty
        end
      end

      context 'when removing a season from a default list' do
        let(:main_work) { create(:work, work_type: 'serie') }
        let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }

        before do
          user.favorites_list.works << main_work
          delete "/api/v1/lists/favorites/works/#{season.slug}"
        end

        it 'removes its main work' do
          expect(user.favorites_list.reload.works).to be_empty
        end
      end
    end

    describe 'POST /api/v1/lists/:slug/works/:work_slug/move' do
      let!(:list) { create(:list, user: user) }
      let!(:first_target) { create(:list, user: user) }
      let!(:second_target) { create(:list, user: user) }
      let!(:work) { create(:work) }
      let(:path) { "/api/v1/lists/#{list.slug}/works/#{work.slug}/move" }

      before { list.works << work }

      context 'when moving the work to other lists' do
        before { post path, params: { list_slugs: [first_target.slug, second_target.slug] }, as: :json }

        it_behaves_like 'successful status'

        it 'removes the work from the list' do
          expect(list.reload.works).not_to include(work)
        end

        it 'adds the work to every target list' do
          expect([first_target, second_target].map { |target| target.works.include?(work) }).to all(be(true))
        end

        it 'returns the list without the work' do
          expect(json_response['works_count']).to eq(0)
        end
      end

      context 'when a target list already holds the work' do
        before do
          first_target.works << work
          post path, params: { list_slugs: [first_target.slug] }, as: :json
        end

        it 'keeps the work once in the target list' do
          expect(first_target.reload.list_works_count).to eq(1)
        end
      end

      context 'when moving the work from "À voir" to "Vu"' do
        let(:to_watch) { user.lists.find_by!(slug: List::TO_WATCH_SLUG) }
        let(:watched) { user.lists.find_by!(slug: List::WATCHED_SLUG) }

        before do
          to_watch.works << work
          post "/api/v1/lists/#{to_watch.slug}/works/#{work.slug}/move",
               params: { list_slugs: [watched.slug] }, as: :json
        end

        it 'keeps the counter of the source list right' do
          expect(to_watch.reload.list_works_count).to eq(0)
        end
      end

      context 'when moving the work to both "À voir" and "Vu"' do
        before { post path, params: { list_slugs: [List::TO_WATCH_SLUG, List::WATCHED_SLUG] }, as: :json }

        it_behaves_like 'unprocessable_entity status'

        it 'keeps the work in the list' do
          expect(list.reload.works).to include(work)
        end
      end

      context 'when a target list belongs to another user' do
        before { post path, params: { list_slugs: [create(:list).slug] }, as: :json }

        it_behaves_like 'unprocessable_entity status'
      end

      context 'when the targets include the list itself' do
        before { post path, params: { list_slugs: [list.slug] }, as: :json }

        it_behaves_like 'unprocessable_entity status'
      end

      context 'without target list' do
        before { post path, params: { list_slugs: [] }, as: :json }

        it_behaves_like 'bad_request status'
      end

      context 'when the work is not in the list' do
        before do
          post "/api/v1/lists/#{first_target.slug}/works/#{work.slug}/move",
               params: { list_slugs: [second_target.slug] }, as: :json
        end

        it_behaves_like 'not_found status'
      end
    end

    describe 'POST /api/v1/lists/:slug/works/:work_slug/copy' do
      let!(:list) { create(:list, user: user) }
      let!(:target) { create(:list, user: user) }
      let!(:work) { create(:work) }

      before { list.works << work }

      context 'when copying the work to another list' do
        before do
          post "/api/v1/lists/#{list.slug}/works/#{work.slug}/copy",
               params: { list_slugs: [target.slug] }, as: :json
        end

        it_behaves_like 'successful status'

        it 'keeps the work in the list' do
          expect(list.reload.works).to include(work)
        end

        it 'adds the work to the target list' do
          expect(target.works).to include(work)
        end

        it 'returns the list with the work' do
          expect(json_response['works_count']).to eq(1)
        end
      end

      context 'when copying the work from "À voir" to "Vu"' do
        let(:to_watch) { user.lists.find_by!(slug: List::TO_WATCH_SLUG) }

        before do
          to_watch.works << work
          post "/api/v1/lists/#{to_watch.slug}/works/#{work.slug}/copy",
               params: { list_slugs: [List::WATCHED_SLUG] }, as: :json
        end

        it_behaves_like 'unprocessable_entity status'

        it 'keeps the work in "À voir"' do
          expect(to_watch.reload.works).to include(work)
        end
      end
    end
  end
end
