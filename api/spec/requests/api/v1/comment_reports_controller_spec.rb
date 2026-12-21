# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::CommentReportsController do
  let(:work) { create(:work) }
  let(:comment) { create(:comment, :published, work: work) }
  let(:path) { "/api/v1/works/#{work.slug}/comments/#{comment.id}/report" }
  let(:params) { { reason: 'spoiler', message: 'The ending is revealed' } }

  before { ActionMailer::Base.deliveries.clear }

  it 'returns unauthorized when not authenticated' do
    post path, params: params

    expect(response).to have_http_status(:unauthorized)
  end

  describe 'POST /api/v1/works/:work_id/comments/:comment_id/report' do
    include_context 'with authenticated user'

    before { post path, params: params }

    it_behaves_like 'created status'

    it 'records the report of the current user' do
      expect(comment.reports.last).to have_attributes(user: user, reason: 'spoiler', status: 'pending')
    end

    it 'alerts the contact mailbox' do
      expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[ENV.fetch('CONTACT_EMAIL')]])
    end

    context 'with an unknown reason' do
      let(:params) { { reason: 'boring' } }

      it_behaves_like 'unprocessable_entity status'
    end

    context 'when the comment was already reported by the user' do
      before { post path, params: params }

      it_behaves_like 'unprocessable_entity status'
    end

    context 'with an own comment' do
      let(:comment) { create(:comment, :published, work: work, user: user) }

      it_behaves_like 'unprocessable_entity status'
    end

    context 'with a private comment of another user' do
      let(:comment) { create(:comment, work: work) }

      it_behaves_like 'not_found status'
    end

    context 'with a comment of another work' do
      let(:comment) { create(:comment, :published) }

      it_behaves_like 'not_found status'

      it 'does not alert the contact mailbox' do
        expect(ActionMailer::Base.deliveries).to be_empty
      end
    end
  end
end
