# frozen_string_literal: true

require 'swagger_helper'

NOTIFICATION_SCHEMA = {
  type: :object,
  properties: {
    id: { type: :integer },
    kind: { type: :string, enum: ['release'] },
    released_on: { type: :string, format: :date },
    created_at: { type: :string, format: 'date-time' },
    read: { type: :boolean },
    work: {
      type: :object,
      properties: {
        slug: { type: :string },
        title: { type: :string },
        work_type: { type: :string },
        poster: { type: :string, nullable: true },
        season_number: { type: :integer, nullable: true },
        parent_title: { type: :string, nullable: true, description: 'Title of the main work of a season' }
      },
      required: ['slug', 'title', 'work_type', 'poster', 'season_number', 'parent_title']
    }
  },
  required: ['id', 'kind', 'released_on', 'created_at', 'read', 'work']
}.freeze

RSpec.describe 'api/v1/notifications', type: :request do
  # Nil for an anonymous request
  let(:current_user) { create(:user) }
  let(:notification) { create(:notification, user: current_user) }

  before do
    sign_in(current_user) if current_user
    notification
  end

  path '/api/v1/notifications' do
    get('list the latest unread notifications of the current user') do
      tags 'Notifications'
      produces 'application/json'

      response(200, 'successful') do
        schema type: :object,
               properties: {
                 notifications: { type: :array, items: NOTIFICATION_SCHEMA },
                 unread_count: { type: :integer }
               },
               required: ['notifications', 'unread_count']

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }
        let(:notification) { nil }

        run_test!
      end
    end
  end

  path '/api/v1/notifications/{id}' do
    parameter name: :id, in: :path, type: :integer

    let(:id) { notification.id }

    patch('mark a notification of the current user as read') do
      tags 'Notifications'
      produces 'application/json'

      response(200, 'successful') do
        schema NOTIFICATION_SCHEMA

        run_test!
      end

      response(404, 'notification of another user') do
        let(:notification) { create(:notification) }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }
        let(:notification) { create(:notification) }

        run_test!
      end
    end
  end

  path '/api/v1/notifications/read_all' do
    post('mark every notification of the current user as read') do
      tags 'Notifications'

      response(204, 'no content') do
        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }
        let(:notification) { nil }

        run_test!
      end
    end
  end
end
