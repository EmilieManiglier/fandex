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

  describe '#account_suspended' do
    let(:user) { create(:user) }
    let(:comment) { 'Comportement abusif' }
    let(:mail) { described_class.with(email: user.email, username: user.username, comment: comment).account_suspended }

    it 'is sent to the suspended user' do
      expect(mail.to).to eq([user.email])
    end

    it 'tells that the account is suspended' do
      expect(mail.subject).to end_with('Votre compte Fandex a été suspendu')
    end

    it 'shows the comment of the admin' do
      expect(mail.html_part.body.decoded).to include('Comportement abusif')
    end

    it 'has a plain text version with the comment of the admin' do
      expect(mail.text_part.body.decoded).to include('Comportement abusif')
    end

    # The user answers it to recover the account
    it 'can be answered by the user' do
      expect(mail.reply_to).to eq([MailerHelper.contact_email])
    end

    context 'without comment' do
      let(:comment) { nil }

      it 'does not show the comment block' do
        expect(mail.html_part.body.decoded).not_to include("Message de l'administrateur")
      end
    end
  end

  describe '#account_reactivated' do
    let(:user) { create(:user) }
    let(:mail) { described_class.with(email: user.email, username: user.username).account_reactivated }

    it 'is sent to the reactivated user' do
      expect(mail.to).to eq([user.email])
    end

    it 'tells that the account is reactivated' do
      expect(mail.subject).to end_with('Votre compte Fandex a été réactivé')
    end

    it 'links to the front app sign in page' do
      expect(mail.html_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/connexion")
    end

    it 'has a plain text version with the sign in link' do
      expect(mail.text_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/connexion")
    end
  end

  describe '#account_closed' do
    let(:mail) { described_class.with(email: 'closed@fandex.fr', username: 'Closed').account_closed }

    it 'is sent to the email of the deleted user' do
      expect(mail.to).to eq(['closed@fandex.fr'])
    end

    it 'tells that the account is deleted' do
      expect(mail.subject).to end_with('Votre compte Fandex a été supprimé')
    end

    it 'tells the user to answer if they did not delete the account' do
      expect(mail.text_part.body.decoded).to include("Vous n'êtes pas à l'origine de cette suppression")
    end

    it 'can be answered by the user' do
      expect(mail.reply_to).to eq([MailerHelper.contact_email])
    end
  end

  describe '#account_deleted' do
    let(:mail) do
      described_class.with(email: 'deleted@fandex.fr', username: 'Deleted', comment: 'Compte en double')
                     .account_deleted
    end

    it 'is sent to the email of the deleted user' do
      expect(mail.to).to eq(['deleted@fandex.fr'])
    end

    it 'tells that the account is deleted' do
      expect(mail.subject).to end_with('Votre compte Fandex a été supprimé')
    end

    it 'greets the deleted user' do
      expect(mail.html_part.body.decoded).to include('Bonjour Deleted')
    end

    it 'shows the comment of the admin' do
      expect(mail.html_part.body.decoded).to include('Compte en double')
    end

    it 'has a plain text version with the comment of the admin' do
      expect(mail.text_part.body.decoded).to include('Compte en double')
    end
  end
end
