# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::NotificationsController do
  describe 'authentication' do
    it 'returns unauthorized when not authenticated' do
      get '/api/v1/notifications'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'authenticated requests' do
    include_context 'with authenticated user'

    describe 'GET /api/v1/notifications' do
      let(:series) { create(:work, title: 'The Bear', work_type: 'serie', poster: 'https://example.com/bear.jpg') }
      let(:season) do
        create(:work, title: 'Saison 3', slug: 'the-bear-3', work_type: 'serie', parent_work: series,
                      season_number: 3, poster: nil)
      end
      let!(:older) { create(:notification, user: user, created_at: 2.days.ago) }
      let!(:latest) { create(:notification, user: user, work: season, released_on: Date.new(2026, 12, 21)) }

      before do
        create(:notification)
        create(:notification, :read, user: user)
        get '/api/v1/notifications'
      end

      it_behaves_like 'successful status'

      it 'returns the unread notifications of the current user, the latest first' do
        expect(json_response['notifications'].pluck('id')).to eq([latest.id, older.id])
      end

      it 'returns the number of unread notifications' do
        expect(json_response['unread_count']).to eq(2)
      end

      it 'returns the notification and its work' do
        expect(json_response['notifications'].first).to include(
          'kind' => 'release', 'released_on' => '2026-12-21', 'read' => false,
          'work' => { 'slug' => 'the-bear-3', 'title' => 'Saison 3', 'work_type' => 'serie',
                      'poster' => 'https://example.com/bear.jpg', 'season_number' => 3, 'parent_title' => 'The Bear' }
        )
      end
    end

    describe 'GET /api/v1/notifications with many notifications' do
      before do
        create_list(:notification, Notification::RECENT_LIMIT + 1, user: user)
        get '/api/v1/notifications'
      end

      it 'returns the latest notifications only' do
        expect(json_response['notifications'].size).to eq(Notification::RECENT_LIMIT)
      end

      it 'counts every unread notification' do
        expect(json_response['unread_count']).to eq(Notification::RECENT_LIMIT + 1)
      end
    end

    describe 'PATCH /api/v1/notifications/:id' do
      let(:notification) { create(:notification, user: user) }

      before { patch "/api/v1/notifications/#{notification.id}" }

      it_behaves_like 'successful status'

      it 'marks the notification as read' do
        expect(notification.reload).to be_read
      end

      it 'returns the notification' do
        expect(json_response['read']).to be(true)
      end

      context 'with the notification of another user' do
        let(:notification) { create(:notification) }

        it_behaves_like 'not_found status'

        it 'leaves it unread' do
          expect(notification.reload).not_to be_read
        end
      end
    end

    describe 'POST /api/v1/notifications/read_all' do
      let!(:notification) { create(:notification, user: user) }
      let!(:other_user_notification) { create(:notification) }

      before { post '/api/v1/notifications/read_all' }

      it_behaves_like 'no_content status'

      it 'marks the notifications of the current user as read' do
        expect(notification.reload).to be_read
      end

      it 'leaves the notifications of the other users unread' do
        expect(other_user_notification.reload).not_to be_read
      end
    end

    describe 'visit tracking' do
      it 'stores the visit of the current user' do
        freeze_time
        get '/api/v1/notifications'
        expect(user.reload.last_seen_at).to eq(Time.current)
      end
    end
  end
end
