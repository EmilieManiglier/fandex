# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::CommentsController do
  describe 'authentication' do
    it 'returns unauthorized when not authenticated' do
      get '/api/v1/works/some-work/comments'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    let!(:work) { create(:work) }

    describe 'GET /api/v1/works/:work_id/comments' do
      let!(:own_comment) { create(:comment, work: work, user: user) }

      before do
        create(:comment, work: work)

        get "/api/v1/works/#{work.slug}/comments"
      end

      it_behaves_like 'successful status'

      it 'returns only the current user comments' do
        expect(json_response.pluck('id')).to eq([own_comment.id])
      end

      it 'only exposes the public fields of the author' do
        expect(json_response.first['author'].keys).to contain_exactly('username', 'avatar')
      end

      context 'when the author publishes their real name' do
        let(:user) { create(:user, firstname: 'Jane', lastname: 'Doe', show_real_name: true) }

        it 'exposes the real name of the author' do
          expect(json_response.first['author']).to include('firstname' => 'Jane', 'lastname' => 'Doe')
        end
      end
    end

    describe 'POST /api/v1/works/:work_id/comments' do
      before do
        post "/api/v1/works/#{work.slug}/comments", params: { content: 'My note' }
      end

      it_behaves_like 'created status'

      it 'creates a private comment for the current user' do
        expect(user.comments.last).to have_attributes(work: work, content: 'My note', visibility: 'private')
      end
    end

    describe 'PATCH /api/v1/works/:work_id/comments/:id' do
      let!(:own_comment) { create(:comment, work: work, user: user) }

      before do
        patch "/api/v1/works/#{work.slug}/comments/#{own_comment.id}", params: { content: 'Changed' }
      end

      it_behaves_like 'successful status'

      it 'updates the current user comment' do
        expect(own_comment.reload.content).to eq('Changed')
      end

      it 'cannot update another user comment' do
        comment = create(:comment, work: work)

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
