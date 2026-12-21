# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/comments', type: :request do
  let(:current_user) { create(:user) }
  let(:work) { create(:work) }
  let(:work_id) { work.slug }

  before { sign_in(current_user) if current_user }

  comment_schema = {
    type: :object,
    properties: {
      id: { type: :integer },
      content: { type: :string },
      visibility: { type: :string, enum: ['private', 'public'] },
      spoiler: { type: :boolean },
      moderated: { type: :boolean },
      own: { type: :boolean, description: 'Written by the signed in user' },
      created_at: { type: :string, format: 'date-time' },
      updated_at: { type: :string, format: 'date-time' },
      author: {
        type: :object,
        properties: {
          username: { type: :string },
          avatar: { type: :string, nullable: true },
          firstname: { type: :string, nullable: true },
          lastname: { type: :string, nullable: true }
        },
        required: ['username']
      }
    },
    required: ['id', 'content', 'visibility', 'spoiler', 'moderated', 'own', 'created_at', 'updated_at', 'author']
  }

  comment_body = {
    type: :object,
    properties: {
      content: { type: :string, maxLength: 5000 },
      visibility: { type: :string, enum: ['private', 'public'] },
      spoiler: { type: :boolean }
    }
  }

  path '/api/v1/works/{work_id}/comments' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'

    get('list the comments of a work') do
      tags 'Comments'
      description 'Returns the published comments of the work, along with the private ones of the signed in user, ' \
                  'newest first. Available without authentication.'
      produces 'application/json'
      parameter name: :page, in: :query, type: :integer, required: false, description: 'Page number, 1 by default'
      parameter name: :limit, in: :query, type: :integer, required: false,
                description: 'Comments per page, 10 by default and 50 at most'
      parameter name: :before, in: :query, type: :integer, required: false,
                description: 'Id of the last comment already loaded: lists the older ones, then count is what is left'

      response(200, 'successful') do
        let(:work) { create(:work, comments: [build(:comment, :published), build(:comment, user: current_user)]) }

        schema type: :object,
               properties: {
                 comments: { type: :array, items: comment_schema },
                 meta: {
                   type: :object,
                   properties: {
                     page: { type: :integer },
                     limit: { type: :integer },
                     count: { type: :integer },
                     next: { type: :integer, description: 'Missing on the last page' },
                     previous: { type: :integer, description: 'Missing on the first page' }
                   },
                   required: ['page', 'limit', 'count']
                 }
               },
               required: ['comments', 'meta']

        run_test!
      end
    end

    post('create a comment on a work') do
      tags 'Comments'
      description 'A comment is private unless published with the public visibility.'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: comment_body.merge(required: ['content'])

      let(:body) { { content: 'My review', visibility: 'public', spoiler: true } }

      response(201, 'created') do
        schema comment_schema

        run_test!
      end

      response(401, 'unauthorized') do
        let(:current_user) { nil }

        run_test!
      end

      response(422, 'invalid comment') do
        let(:body) { { content: '' } }

        run_test!
      end
    end
  end

  path '/api/v1/works/{work_id}/comments/{id}' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'
    parameter name: :id, in: :path, type: :integer, description: 'Comment id'

    let(:id) { create(:comment, work: work, user: current_user).id }

    patch('update an own comment') do
      tags 'Comments'
      description 'A comment hidden by the moderation cannot be published again.'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: comment_body

      let(:body) { { visibility: 'public' } }

      response(200, 'successful') do
        schema comment_schema

        run_test!
      end

      response(404, 'comment of another user') do
        let(:id) { create(:comment, :published, work: work).id }

        run_test!
      end

      response(422, 'moderated comment published again') do
        let(:id) { create(:comment, work: work, user: current_user, moderated_at: Time.current).id }

        run_test!
      end
    end

    delete('delete an own comment') do
      tags 'Comments'

      response(204, 'no content') do
        run_test!
      end
    end
  end
end
