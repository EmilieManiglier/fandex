# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeviseMailer do
  describe '#confirmation_instructions' do
    let(:code) { '042137' }
    let(:mail) { described_class.confirmation_instructions(create(:user, :unconfirmed), code) }

    it 'displays the confirmation code' do
      expect(mail.html_part.body.decoded).to include(code)
    end

    it 'mentions how long the code is valid' do
      expect(mail.html_part.body.decoded).to include('30 minutes')
    end

    it 'has a plain text version with the code' do
      expect(mail.text_part.body.decoded).to include(code)
    end

    it 'does not link to the front app, as the code is typed there' do
      expect(mail.html_part.body.decoded).not_to include('confirmation?token=')
    end

    context 'with a new email chosen on the profile' do
      let(:user) { create(:user).tap { |user| user.unconfirmed_email = 'new.email@fandex.fr' } }
      let(:mail) { described_class.confirmation_instructions(user, code, to: user.unconfirmed_email) }

      it 'is sent to the new email' do
        expect(mail.to).to eq(['new.email@fandex.fr'])
      end

      it 'tells about the email change' do
        expect(mail.html_part.body.decoded).to include('Confirmez votre nouvelle adresse')
      end
    end
  end

  describe '#email_changed' do
    let(:user) { create(:user).tap { |user| user.unconfirmed_email = 'new.email@fandex.fr' } }
    let(:mail) { described_class.email_changed(user) }

    it 'is sent to the current email' do
      expect(mail.to).to eq([user.email])
    end

    it 'mentions the new email' do
      expect(mail.html_part.body.decoded).to include('new.email@fandex.fr')
    end

    it 'links to the profile, where the change can be cancelled' do
      expect(mail.html_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/profil/mes-informations")
    end

    it 'has a plain text version with the new email' do
      expect(mail.text_part.body.decoded).to include('new.email@fandex.fr')
    end
  end

  describe '#reset_password_instructions' do
    let(:token) { 'reset-token' }
    let(:body) { mail.html_part.body.decoded }

    context 'with a user' do
      let(:mail) { described_class.reset_password_instructions(create(:user), token) }

      it 'is sent from the no-reply address' do
        expect(mail.from).to eq([ENV.fetch('NO_REPLY_EMAIL')])
      end

      it 'displays the sender name' do
        expect(mail[:from].display_names).to eq([ENV.fetch('NO_REPLY_EMAIL_NAME')])
      end

      it 'redirects replies to the contact address' do
        expect(mail.reply_to).to eq([ENV.fetch('CONTACT_EMAIL')])
      end

      it 'links to the front app reset password page' do
        expect(body).to include("#{ENV.fetch('WEB_BASE_URL')}/nouveau-mot-de-passe?token=#{token}")
      end

      it 'mentions how long the link is valid' do
        expect(body).to include('6 heures')
      end

      it 'has a plain text version with the reset link' do
        expect(mail.text_part.body.decoded).to include("nouveau-mot-de-passe?token=#{token}")
      end
    end

    context 'with an admin user' do
      let(:admin_user) { create(:admin_user) }
      let(:mail) { described_class.reset_password_instructions(admin_user, token) }

      it 'is sent to the admin user' do
        expect(mail.to).to eq([admin_user.email])
      end

      it 'links to the back office reset password page' do
        expect(body).to include("/admin/password/edit?reset_password_token=#{token}")
      end

      it 'does not link to the front app' do
        expect(body).not_to include('nouveau-mot-de-passe')
      end
    end
  end
end
