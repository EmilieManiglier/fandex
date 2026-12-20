# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ContactMailer do
  describe '#new_message' do
    let(:contact) do
      {
        'name' => 'Jane',
        'email' => 'jane@example.com',
        'subject' => 'media_request',
        'work_title' => 'Solo Leveling',
        'message' => 'Could you add this manhwa please?'
      }
    end
    let(:user) { nil }
    let(:mail) { described_class.with(contact: contact, user: user).new_message }

    it 'is delivered by the job which does not log its arguments' do
      expect(described_class.delivery_job).to eq(PrivateMailDeliveryJob)
    end

    it 'is sent to the contact mailbox' do
      expect(mail.to).to eq([ENV.fetch('CONTACT_EMAIL')])
    end

    it 'is sent from the no-reply address' do
      expect(mail.from).to eq([ENV.fetch('NO_REPLY_EMAIL', 'no-reply@fandex.fr')])
    end

    it 'replies to the author of the message' do
      expect(mail.reply_to).to eq(['jane@example.com'])
    end

    it 'has the subject and the author in its title' do
      expect(mail.subject).to end_with("[Contact] Demande d'ajout d'une œuvre - Jane")
    end

    it 'contains the message' do
      expect(mail.html_part.body.decoded).to include('Could you add this manhwa please?')
    end

    it 'contains the requested work' do
      expect(mail.html_part.body.decoded).to include('Solo Leveling')
    end

    it 'has a plain text version with the message' do
      expect(mail.text_part.body.decoded).to include('Could you add this manhwa please?')
    end

    it 'does not say that it is an automatic email' do
      expect(mail.html_part.body.decoded).not_to include(I18n.t('mailer.layout.automatic_email'))
    end

    it 'tells when the author is not signed in' do
      expect(mail.text_part.body.decoded).to include('Visiteur non connecté')
    end

    it 'escapes the HTML of the message' do
      contact['message'] = '<script>alert("xss")</script>'
      expect(mail.html_part.body.decoded).not_to include('<script>')
    end

    context 'when the author is signed in' do
      let(:user) { create(:user) }

      it 'contains the account of the author' do
        expect(mail.text_part.body.decoded).to include(user.username)
      end
    end
  end
end
