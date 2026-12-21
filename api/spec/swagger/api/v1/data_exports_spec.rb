# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/data_export', type: :request do
  # Nil for an anonymous request
  let(:current_user) { create(:user) }

  before { sign_in(current_user) if current_user }

  path '/api/v1/data_export' do
    get('download the personal data of the current user, as a JSON file') do
      tags 'Users'
      produces 'application/json'

      response(200, 'successful') do
        schema type: :object,
               properties: {
                 exported_at: { type: :string, format: 'date-time' },
                 account: { type: :object },
                 terms_acceptances: { type: :array, items: { type: :object } },
                 lists: { type: :array, items: { type: :object } },
                 work_ratings: { type: :array, items: { type: :object } },
                 season_ratings: { type: :array, items: { type: :object } },
                 progresses: { type: :array, items: { type: :object } },
                 watch_dates: { type: :array, items: { type: :object } },
                 comments: { type: :array, items: { type: :object } },
                 comment_reports: { type: :array, items: { type: :object } }
               },
               required: ['exported_at', 'account', 'terms_acceptances', 'lists', 'work_ratings', 'season_ratings',
                          'progresses', 'watch_dates', 'comments', 'comment_reports']

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end
    end
  end

  path '/api/v1/data_export.html' do
    get('download the personal data of the current user, as a standalone HTML page to read them') do
      tags 'Users'
      produces 'text/html'

      response(200, 'successful') do
        run_test!
      end
    end
  end
end
