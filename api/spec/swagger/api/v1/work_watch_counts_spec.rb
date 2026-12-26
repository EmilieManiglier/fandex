# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/work_watch_counts', type: :request do
  # Nil for an anonymous request
  let(:current_user) { create(:user) }
  let(:work) { create(:work) }
  let(:work_id) { work.slug }
  let(:in_watched_list) { true }

  before do
    sign_in(current_user) if current_user
    create(:list_work, list: current_user.lists.find_by!(slug: List::WATCHED_SLUG), work: work) if in_watched_list
  end

  path '/api/v1/works/{work_id}/watch_count' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'

    put('set the number of times the current user watched or read a work of their "Vu" list') do
      tags 'Work watch counts'
      consumes 'application/json'
      produces 'application/json'
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: { count: { type: :integer, description: "1 to #{WorkWatchCount::MAX_COUNT}, rewatches included" } },
        required: ['count']
      }

      let(:body) { { count: 2 } }

      response(200, 'updated') do
        schema type: :object, properties: { count: { type: :integer } }, required: ['count']

        run_test!
      end

      response(422, 'invalid count') do
        let(:body) { { count: 0 } }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }
        let(:in_watched_list) { false }

        run_test!
      end

      response(404, 'work not in the "Vu" list') do
        let(:in_watched_list) { false }

        run_test!
      end
    end
  end
end
