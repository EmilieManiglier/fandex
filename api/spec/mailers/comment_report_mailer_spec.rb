# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CommentReportMailer do
  describe '#new_report' do
    let(:work) { create(:work, title: 'Dune') }
    let(:comment) { create(:comment, :published, work: work, content: '<p>Spoiler: Paul</p><p>becomes emperor</p>') }
    let(:report) { create(:comment_report, comment: comment, reason: 'spoiler', message: 'Not hidden') }
    let(:mail) { described_class.with(report: report).new_report }

    it 'is delivered by the job which does not log its arguments' do
      expect(described_class.delivery_job).to eq(PrivateMailDeliveryJob)
    end

    it 'is sent to the contact mailbox' do
      expect(mail.to).to eq([ENV.fetch('CONTACT_EMAIL')])
    end

    it 'has the reason and the work in its title' do
      expect(mail.subject).to end_with('[Signalement] Spoiler non signalé - Dune')
    end

    it 'contains the comment as plain text' do
      expect(mail.text_part.body.decoded).to include("Spoiler: Paul\nbecomes emperor")
    end

    it 'contains the message of the report' do
      expect(mail.html_part.body.decoded).to include('Not hidden')
    end

    it 'contains the author of the comment' do
      expect(mail.text_part.body.decoded).to include(comment.user.username)
    end

    it 'links to the report in the back office' do
      expect(mail.text_part.body.decoded).to include("/admin/comment_reports/#{report.id}")
    end

    it 'escapes the HTML of the message' do
      report.update!(message: '<script>alert("xss")</script>')
      expect(mail.html_part.body.decoded).not_to include('<script>')
    end
  end
end
