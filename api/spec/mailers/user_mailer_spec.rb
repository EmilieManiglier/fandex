# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UserMailer do
  describe '#sign_up_attempt' do
    let(:user) { create(:user) }
    let(:mail) { described_class.sign_up_attempt(user) }

    it 'is sent to the owner of the account' do
      expect(mail.to).to eq([user.email])
    end

    it 'tells that the account already exists' do
      expect(mail.subject).to end_with('Vous avez déjà un compte Fandex')
    end

    it 'links to the front app sign in page' do
      expect(mail.html_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/connexion")
    end

    it 'has a plain text version with the sign in link' do
      expect(mail.text_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/connexion")
    end
  end
end
