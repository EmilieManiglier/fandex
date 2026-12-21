# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::UserComments' do
  let(:work) { create(:work, title: 'Dune') }
  let!(:published_comment) { create(:comment, :published, work: work, content: '<p>A public review</p>') }

  before do
    create(:comment, work: work, content: '<p>A private note</p>')
    sign_in(create(:admin_user))
  end

  describe 'GET /admin/user_comments' do
    before { get '/admin/user_comments', as: :html }

    it_behaves_like 'successful status'

    it 'lists the published comments' do
      expect(response.body).to include('A public review')
    end

    it 'does not list the private notes' do
      expect(response.body).not_to include('A private note')
    end
  end

  describe 'GET /admin/user_comments with the reported scope' do
    let!(:reported_comment) { create(:comment_report).comment }

    before { get '/admin/user_comments', params: { scope: 'signales' }, as: :html }

    it 'lists the comments with a pending report' do
      expect(response.body).to include("/admin/user_comments/#{reported_comment.id}\"")
    end

    it 'leaves out the comments without report' do
      expect(response.body).not_to include("/admin/user_comments/#{published_comment.id}\"")
    end
  end

  describe 'GET /admin/user_comments filtered by work' do
    before do
      create(:comment, :published, content: '<p>About another work</p>')
      get '/admin/user_comments', params: { q: { work_title_cont: 'Dune' } }, as: :html
    end

    it 'lists only the comments of the matching works' do
      expect(response.body).not_to include('About another work')
    end
  end

  describe 'GET /admin/user_comments/:id' do
    let!(:report) { create(:comment_report, comment: published_comment, reason: 'spam') }

    before { get "/admin/user_comments/#{published_comment.id}", as: :html }

    it 'links to the reports of the comment' do
      expect(response.body).to include("/admin/comment_reports/#{report.id}")
    end
  end

  describe 'GET /admin/user_comments/:id of a private note' do
    let(:private_comment) { create(:comment) }

    before { get "/admin/user_comments/#{private_comment.id}", as: :html }

    it 'does not show it' do
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'GET /admin/user_comments/:id of a reported comment made private by its author' do
    let(:report) { create(:comment_report) }

    before do
      report.comment.update!(visibility: 'private')
      get "/admin/user_comments/#{report.comment.id}", as: :html
    end

    it_behaves_like 'successful status'
  end
end
