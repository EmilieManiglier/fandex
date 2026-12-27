# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/release_alerts', type: :request do
  # Nil for an anonymous request
  let(:current_user) { create(:user) }
  let(:work) { create(:work, status: 'upcoming', release_date: 1.month.from_now.to_date) }
  let(:work_id) { work.slug }
  let(:existing_alert) { nil }

  before do
    sign_in(current_user) if current_user
    existing_alert
  end

  path '/api/v1/works/{work_id}/release_alert' do
    parameter name: :work_id, in: :path, type: :string, description: 'Work slug'

    put('ask to be told by email as soon as an upcoming work is released') do
      tags 'Release alerts'

      response(204, 'alert created, or already existing') do
        run_test!
      end

      response(422, 'work already released') do
        let(:work) { create(:work, status: 'finished', release_date: '2020-01-01') }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end

      response(404, 'unknown work') do
        let(:work_id) { 'unknown' }

        run_test!
      end
    end

    delete('cancel the release alert of the current user on a work') do
      tags 'Release alerts'

      response(204, 'no content') do
        let(:existing_alert) { create(:release_alert, user: current_user, work: work) }

        run_test!
      end

      response(401, 'not authenticated') do
        let(:current_user) { nil }

        run_test!
      end

      response(404, 'no alert') do
        run_test!
      end
    end
  end
end
