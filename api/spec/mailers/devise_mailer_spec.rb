# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeviseMailer do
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
