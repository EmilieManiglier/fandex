# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReleaseNotifier do
  subject(:notify) { described_class.call(date: today) }

  let(:today) { Date.new(2026, 12, 21) }
  let(:user) { create(:user, created_at: 2.months.ago, last_seen_at: 1.month.ago) }
  let(:to_watch) { user.lists.find_by!(slug: List::TO_WATCH_SLUG) }
  let(:movie) { create(:work, work_type: 'movie', release_date: today) }

  before { travel_to today.in_time_zone.change(hour: 8) }

  def add_to_list(work, list = to_watch)
    create(:list_work, list: list, work: work)
  end

  describe 'notifications' do
    it 'notifies the users of a listed work released today' do
      add_to_list(movie)
      notify
      expect(user.notifications.pluck(:work_id, :released_on)).to eq([[movie.id, today]])
    end

    it 'notifies the users of a work in a custom list' do
      add_to_list(movie, create(:list, user: user))
      notify
      expect(user.notifications.count).to eq(1)
    end

    it 'catches up the releases of the previous days' do
      add_to_list(create(:work, release_date: today - described_class::CATCH_UP_DAYS))
      notify
      expect(user.notifications.count).to eq(1)
    end

    it 'leaves out the older releases' do
      add_to_list(create(:work, release_date: today - described_class::CATCH_UP_DAYS - 1))
      notify
      expect(user.notifications).to be_empty
    end

    it 'leaves out the upcoming releases' do
      add_to_list(create(:work, release_date: today + 1))
      notify
      expect(user.notifications).to be_empty
    end

    it 'notifies a work listed in several lists once' do
      add_to_list(movie)
      add_to_list(movie, create(:list, user: user))
      notify
      expect(user.notifications.count).to eq(1)
    end

    it 'notifies nothing twice' do
      add_to_list(movie)
      described_class.call(date: today)
      expect(notify[:notified]).to eq(0)
    end

    it 'returns the number of notifications created' do
      add_to_list(movie)
      expect(notify[:notified]).to eq(1)
    end

    it 'leaves out the suspended users' do
      add_to_list(movie)
      user.suspend!
      notify
      expect(user.notifications).to be_empty
    end

    context 'with a series' do
      # Seasons of a series released on the given dates
      def create_seasons(series, *release_dates)
        release_dates.each.with_index(1).map do |release_date, number|
          create(:work, work_type: 'serie', parent_work: series, season_number: number, release_date: release_date)
        end
      end

      let(:series) { create(:work, work_type: 'serie', release_date: Date.new(2022, 6, 23)) }

      it 'notifies the users of the main work about a new season' do
        new_season = create_seasons(series, series.release_date, today).last
        add_to_list(series)
        notify
        expect(user.notifications.pluck(:work_id)).to eq([new_season.id])
      end

      it 'notifies the first season of a new series through the main work only' do
        series.update!(release_date: today)
        create_seasons(series, today, today + 30)
        add_to_list(series)
        notify
        expect(user.notifications.pluck(:work_id)).to eq([series.id])
      end

      it 'notifies the first season of a new series to the users who listed the season only' do
        series.update!(release_date: today)
        first_season = create_seasons(series, today, today + 30).first
        add_to_list(first_season, create(:list, user: user))
        notify
        expect(user.notifications.pluck(:work_id)).to eq([first_season.id])
      end
    end
  end

  describe 'emails' do
    before { add_to_list(movie) }

    it 'sends the releases by email to the users without recent visit' do
      expect { notify }.to change(ActionMailer::Base.deliveries, :count).by(1)
    end

    it 'marks the notifications sent by email' do
      notify
      expect(user.notifications.first.emailed_at).to be_present
    end

    it 'returns the number of emails sent' do
      expect(notify[:emailed]).to eq(1)
    end

    it 'sends nothing to the users who visited the site recently' do
      user.update!(last_seen_at: 2.days.ago)
      expect { notify }.not_to change(ActionMailer::Base.deliveries, :count)
    end

    it 'sends nothing to the users who turned the release emails off' do
      user.update!(release_email_notifications: false)
      expect { notify }.not_to change(ActionMailer::Base.deliveries, :count)
    end

    it 'sends nothing twice' do
      described_class.call(date: today)
      expect { notify }.not_to change(ActionMailer::Base.deliveries, :count)
    end

    it 'sends nothing about the notifications already read' do
      create(:notification, :read, user: user, work: movie)
      expect { notify }.not_to change(ActionMailer::Base.deliveries, :count)
    end

    it 'gathers the releases of a user in a single email' do
      add_to_list(create(:work, release_date: today - 1))
      notify
      expect(ActionMailer::Base.deliveries.last.subject).to end_with('2 œuvres que vous suivez viennent de sortir')
    end

    context 'when an email fails' do
      before do
        allow(ReleaseMailer).to receive(:releases).and_raise(StandardError, 'Mailjet is down')
        allow(Sentry).to receive(:capture_exception)
      end

      it 'keeps the notifications to send them on the next run' do
        notify
        expect(user.notifications.not_emailed.count).to eq(1)
      end

      it 'reports the error' do
        notify
        expect(Sentry).to have_received(:capture_exception)
      end
    end
  end

  describe 'release alerts' do
    # Asked while the work was upcoming: it is released now
    def alert(work)
      build(:release_alert, user: user, work: work).tap { it.save!(validate: false) }
    end

    before { user.update!(last_seen_at: 1.hour.ago, release_email_notifications: false) }

    it 'notifies a released work the user asked an alert for' do
      alert(movie)
      notify
      expect(user.notifications.pluck(:work_id)).to eq([movie.id])
    end

    it 'sends the alert by email even to a user who visited the site recently and turned the emails off' do
      alert(movie)
      expect { notify }.to change(ActionMailer::Base.deliveries, :count).by(1)
    end

    it 'deletes the alert once sent' do
      alert(movie)
      notify
      expect(user.release_alerts).to be_empty
    end

    it 'gathers the alerted works released the same day in a single email' do
      alert(movie)
      alert(create(:work, release_date: today))
      notify
      expect(ActionMailer::Base.deliveries.last.subject).to end_with('2 œuvres que vous suivez viennent de sortir')
    end

    it 'leaves out of the email the listed works of a user who visited the site recently' do
      alert(movie)
      add_to_list(create(:work, title: 'Listed only', release_date: today))
      notify
      expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).not_to include('Listed only')
    end

    it 'adds the listed works to the email of an inactive user who wants them' do
      user.update!(last_seen_at: 1.month.ago, release_email_notifications: true)
      alert(movie)
      add_to_list(create(:work, title: 'Listed only', release_date: today))
      notify
      expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).to include('Listed only')
    end

    it 'sends a single notification for a work both listed and alerted' do
      alert(movie)
      add_to_list(movie)
      notify
      expect(user.notifications.count).to eq(1)
    end

    it 'keeps the alert of a work not released yet' do
      upcoming = create(:release_alert, user: user)
      notify
      expect(user.release_alerts).to contain_exactly(upcoming)
    end

    context 'when the email fails' do
      before do
        allow(ReleaseMailer).to receive(:releases).and_raise(StandardError, 'Mailjet is down')
        allow(Sentry).to receive(:capture_exception)
      end

      it 'keeps the alert to send it on the next run' do
        alert(movie)
        notify
        expect(user.release_alerts.count).to eq(1)
      end
    end
  end
end
