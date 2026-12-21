# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::CommentsController do
  let!(:work) { create(:work) }

  describe 'unauthenticated requests' do
    describe 'GET /api/v1/works/:work_id/comments' do
      let!(:published_comment) { create(:comment, :published, work: work) }

      before do
        create(:comment, work: work)

        get "/api/v1/works/#{work.slug}/comments"
      end

      it_behaves_like 'successful status'

      it 'returns only the published comments' do
        expect(json_response['comments'].pluck('id')).to eq([published_comment.id])
      end
    end

    it 'returns unauthorized when creating a comment' do
      post "/api/v1/works/#{work.slug}/comments", params: { content: 'My note' }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    describe 'GET /api/v1/works/:work_id/comments' do
      let!(:own_comment) { create(:comment, work: work, user: user, created_at: 1.day.ago) }
      let!(:published_comment) { create(:comment, :published, work: work, spoiler: true) }

      before do
        create(:comment, work: work)
        create(:comment, :published)

        get "/api/v1/works/#{work.slug}/comments"
      end

      it_behaves_like 'successful status'

      it 'returns the published comments of the work and the own private ones, newest first' do
        expect(json_response['comments'].pluck('id')).to eq([published_comment.id, own_comment.id])
      end

      it 'tells which comments contain spoilers' do
        expect(json_response['comments'].first['spoiler']).to be(true)
      end

      it 'only exposes the public fields of the author' do
        expect(json_response['comments'].first['author'].keys).to contain_exactly('username', 'avatar')
      end

      it 'returns the pagination' do
        expect(json_response['meta']).to include('page' => 1, 'count' => 2)
      end

      it 'has no next page after the last one' do
        expect(json_response['meta']).not_to have_key('next')
      end

      context 'when the author publishes their real name' do
        let(:user) { create(:user, firstname: 'Jane', lastname: 'Doe', show_real_name: true) }

        it 'exposes the real name of the author' do
          expect(json_response['comments'].last['author']).to include('firstname' => 'Jane', 'lastname' => 'Doe')
        end
      end
    end

    describe 'GET /api/v1/works/:work_id/comments with pagination' do
      let!(:comments) { create_list(:comment, 3, :published, work: work, created_at: 1.day.ago) }

      before { get "/api/v1/works/#{work.slug}/comments", params: params }

      context 'with a limit' do
        let(:params) { { limit: 2 } }

        it 'returns the first page' do
          expect(json_response['comments'].pluck('id')).to eq(comments.map(&:id).last(2).reverse)
        end

        it 'tells the next page' do
          expect(json_response['meta']['next']).to eq(2)
        end
      end

      context 'with the next page' do
        let(:params) { { limit: 2, page: 2 } }

        it 'returns the remaining comments' do
          expect(json_response['comments'].pluck('id')).to eq([comments.first.id])
        end
      end

      context 'with a limit above the maximum' do
        let(:params) { { limit: 1_000 } }

        it 'caps the limit' do
          expect(json_response['meta']['limit']).to eq(described_class::MAX_LIMIT)
        end
      end

      context 'without a limit' do
        let(:params) { {} }

        it 'uses the default limit' do
          expect(json_response['meta']['limit']).to eq(described_class::DEFAULT_LIMIT)
        end
      end
    end

    describe 'POST /api/v1/works/:work_id/comments' do
      let(:params) { { content: 'My note' } }

      before do
        post "/api/v1/works/#{work.slug}/comments", params: params
      end

      it_behaves_like 'created status'

      it 'creates a private comment for the current user' do
        expect(user.comments.last).to have_attributes(work: work, content: 'My note', visibility: 'private')
      end

      context 'when publishing a comment with spoilers' do
        let(:params) { { content: 'My review', visibility: 'public', spoiler: true } }

        it 'creates a published spoiler comment' do
          expect(user.comments.last).to have_attributes(visibility: 'public', spoiler: true)
        end
      end

      context 'with an unknown visibility' do
        let(:params) { { content: 'My note', visibility: 'friends' } }

        it_behaves_like 'unprocessable_entity status'
      end
    end

    describe 'PATCH /api/v1/works/:work_id/comments/:id' do
      let!(:own_comment) { create(:comment, work: work, user: user) }
      let(:params) { { content: 'Changed' } }

      before do
        patch "/api/v1/works/#{work.slug}/comments/#{own_comment.id}", params: params
      end

      it_behaves_like 'successful status'

      it 'updates the current user comment' do
        expect(own_comment.reload.content).to eq('Changed')
      end

      context 'when publishing the comment' do
        let(:params) { { visibility: 'public' } }

        it 'publishes the comment' do
          expect(own_comment.reload.visibility).to eq('public')
        end
      end

      context 'when publishing a moderated comment' do
        let!(:own_comment) { create(:comment, work: work, user: user, moderated_at: Time.current) }
        let(:params) { { visibility: 'public' } }

        it_behaves_like 'unprocessable_entity status'
      end
    end

    describe 'PATCH /api/v1/works/:work_id/comments/:id of another user' do
      let(:comment) { create(:comment, :published, work: work) }

      before do
        patch "/api/v1/works/#{work.slug}/comments/#{comment.id}", params: { content: 'Changed' }
      end

      it_behaves_like 'not_found status'

      it 'does not update the comment' do
        expect(comment.reload.content).to eq('A personal note about this work.')
      end
    end

    describe 'DELETE /api/v1/works/:work_id/comments/:id' do
      let!(:comment) { create(:comment, work: work, user: user) }

      before do
        delete "/api/v1/works/#{work.slug}/comments/#{comment.id}"
      end

      it_behaves_like 'no_content status'

      it 'deletes the current user comment' do
        expect(Comment.exists?(comment.id)).to be(false)
      end
    end
  end
end
