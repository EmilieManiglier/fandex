# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::ReleaseAlertsController do
  let(:upcoming_work) { create(:work, status: 'upcoming', release_date: 1.month.from_now.to_date) }

  describe 'authentication' do
    it 'returns unauthorized when not authenticated' do
      put "/api/v1/works/#{upcoming_work.slug}/release_alert"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    describe 'PUT /api/v1/works/:work_id/release_alert' do
      context 'with an upcoming work' do
        before { put "/api/v1/works/#{upcoming_work.slug}/release_alert" }

        it_behaves_like 'no_content status'

        it 'creates an alert for the current user' do
          expect(user.release_alerts.pluck(:work_id)).to eq([upcoming_work.id])
        end
      end

      context 'with an existing alert' do
        before do
          create(:release_alert, user: user, work: upcoming_work)
          put "/api/v1/works/#{upcoming_work.slug}/release_alert"
        end

        it_behaves_like 'no_content status'

        it 'keeps a single alert' do
          expect(user.release_alerts.count).to eq(1)
        end
      end

      context 'with a work already released' do
        let(:released_work) { create(:work, status: 'finished', release_date: '2020-01-01') }

        before { put "/api/v1/works/#{released_work.slug}/release_alert" }

        it_behaves_like 'unprocessable_entity status'

        it 'creates no alert' do
          expect(user.release_alerts).to be_empty
        end
      end

      context 'with an unknown work' do
        before { put '/api/v1/works/unknown/release_alert' }

        it_behaves_like 'not_found status'
      end
    end

    describe 'DELETE /api/v1/works/:work_id/release_alert' do
      context 'with an alert of the current user' do
        before do
          create(:release_alert, user: user, work: upcoming_work)
          delete "/api/v1/works/#{upcoming_work.slug}/release_alert"
        end

        it_behaves_like 'no_content status'

        it 'deletes the alert' do
          expect(user.release_alerts).to be_empty
        end
      end

      context 'with the alert of another user only' do
        let!(:other_alert) { create(:release_alert, work: upcoming_work) }

        before { delete "/api/v1/works/#{upcoming_work.slug}/release_alert" }

        it_behaves_like 'not_found status'

        it 'keeps the alert of the other user' do
          expect(ReleaseAlert.exists?(other_alert.id)).to be(true)
        end
      end
    end
  end
end
