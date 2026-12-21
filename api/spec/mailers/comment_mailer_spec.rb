# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CommentMailer do
  describe '#moderated' do
    let(:params) do
      {
        email: 'jane@example.com',
        username: 'Jane',
        work_title: 'Dune',
        work_slug: 'dune',
        content: 'Paul becomes emperor',
        reason: 'spoiler',
        comment: nil
      }
    end
    let(:mail) { described_class.with(**params).moderated }

    it 'is delivered by the job which does not log its arguments' do
      expect(described_class.delivery_job).to eq(PrivateMailDeliveryJob)
    end

    it 'is sent to the author of the comment' do
      expect(mail.to).to eq(['jane@example.com'])
    end

    it 'names the work in its title' do
      expect(mail.subject).to end_with('Votre commentaire sur « Dune » a été masqué')
    end

    it 'gives the reason of the report' do
      expect(mail.text_part.body.decoded).to include('Spoiler non signalé')
    end

    it 'contains the hidden comment' do
      expect(mail.html_part.body.decoded).to include('Paul becomes emperor')
    end

    it 'links to the page of the work' do
      expect(mail.text_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/catalogue/dune")
    end

    it 'can be answered to contest the decision' do
      expect(mail.html_part.body.decoded).not_to include(I18n.t('mailer.layout.automatic_email'))
    end

    it 'escapes the HTML of the comment' do
      params[:content] = '<script>alert("xss")</script>'
      expect(mail.html_part.body.decoded).not_to include('<script>')
    end

    it 'leaves out the comment of the admin when there is none' do
      expect(mail.text_part.body.decoded).not_to include(I18n.t('mailer.admin_comment.label'))
    end

    context 'with a comment of the admin' do
      before { params[:comment] = 'Merci de masquer la fin.' }

      it 'contains the comment of the admin' do
        expect(mail.text_part.body.decoded).to include('Merci de masquer la fin.')
      end
    end
  end
end
