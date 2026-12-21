# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/comment_reports', type: :request do
  let(:current_user) { create(:user) }
  let(:work) { create(:work) }
  let(:work_id) { work.slug }
  let(:comment_id) { create(:comment, :published, work: work).id }

  before { sign_in(current_user) if current_user }

  path '/api/v1/works/{work_id}/comments/{comment_id}/report' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'
    parameter name: :comment_id, in: :path, type: :integer, description: 'Comment id'

    post('report a published comment of another user') do
      tags 'Comments'
      description 'Alerts the admins, who may hide the comment from the community. A user reports a comment once.'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: {
          reason: { type: :string, enum: CommentReport.reasons.keys },
          message: { type: :string, maxLength: CommentReport::MESSAGE_MAX_LENGTH }
        },
        required: ['reason']
      }

      let(:body) { { reason: 'spoiler', message: 'The ending is revealed' } }

      response(201, 'created') do
        schema type: :object,
               properties: {
                 id: { type: :integer },
                 reason: { type: :string, enum: CommentReport.reasons.keys },
                 message: { type: :string, nullable: true },
                 status: { type: :string, enum: CommentReport.statuses.keys },
                 created_at: { type: :string, format: 'date-time' }
               },
               required: ['id', 'reason', 'message', 'status', 'created_at']

        run_test!
      end

      response(401, 'unauthorized') do
        let(:current_user) { nil }

        run_test!
      end

      response(404, 'private comment of another user') do
        let(:comment_id) { create(:comment, work: work).id }

        run_test!
      end

      response(422, 'own comment or comment already reported') do
        let(:comment_id) { create(:comment, :published, work: work, user: current_user).id }

        run_test!
      end
    end
  end
end
