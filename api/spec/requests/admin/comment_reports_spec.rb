# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::CommentReports' do
  let(:comment) { create(:comment, :published, content: '<p>Reported comment</p>') }
  let(:report) { create(:comment_report, comment: comment) }

  before { sign_in(create(:admin_user)) }

  describe 'GET /admin/comment_reports' do
    before do
      report
      get '/admin/comment_reports', as: :html
    end

    it_behaves_like 'successful status'

    it 'lists the pending reports with the reported comment' do
      expect(response.body).to include('Reported comment')
    end
  end

  describe 'GET /admin/comment_reports/:id' do
    before { get "/admin/comment_reports/#{report.id}", as: :html }

    it 'shows the modal asking for a comment before hiding the comment' do
      expect(response.body).to include('moderate-comment-modal')
    end
  end

  describe 'PUT /admin/comment_reports/:id/moderate' do
    let(:last_mail_text) { ActionMailer::Base.deliveries.last.text_part.body.decoded }

    before do
      ActionMailer::Base.deliveries.clear
      put "/admin/comment_reports/#{report.id}/moderate", params: { comment: 'Merci de rester courtois.' }, as: :html
    end

    it 'takes the comment back from the community' do
      expect(comment.reload.visibility).to eq('private')
    end

    it 'resolves the report' do
      expect(report.reload.status).to eq('resolved')
    end

    it 'tells the author of the comment by email' do
      expect(ActionMailer::Base.deliveries.last.to).to eq([comment.user.email])
    end

    it 'sends the comment of the admin to the author' do
      expect(last_mail_text).to include('Merci de rester courtois.')
    end
  end

  describe 'PUT /admin/comment_reports/:id/dismiss' do
    before { put "/admin/comment_reports/#{report.id}/dismiss", as: :html }

    it 'dismisses the report' do
      expect(report.reload.status).to eq('dismissed')
    end

    it 'keeps the comment published' do
      expect(comment.reload.visibility).to eq('public')
    end
  end
end
