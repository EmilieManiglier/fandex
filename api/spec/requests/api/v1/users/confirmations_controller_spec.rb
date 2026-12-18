# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::ConfirmationsController do
  let(:user) { create(:user, :unconfirmed) }

  describe '#POST /api/v1/users/confirmation' do
    context 'with an unconfirmed email' do
      before do
        user.update!(confirmation_sent_at: 1.hour.ago)
        ActionMailer::Base.deliveries.clear
        post '/api/v1/users/confirmation', params: { user: { email: user.email } }
      end

      it 'returns accepted http status code' do
        expect(response).to have_http_status(:accepted)
      end

      it 'sends a new code' do
        expect(ActionMailer::Base.deliveries.last.to).to eq([user.email])
      end
    end

    context 'with an unknown email' do
      before do
        ActionMailer::Base.deliveries.clear
        post '/api/v1/users/confirmation', params: { user: { email: 'unknown@mail.com' } }
      end

      # Same response as a registered email, so that registered emails are not disclosed
      it 'returns accepted http status code' do
        expect(response).to have_http_status(:accepted)
      end

      it 'does not send any email' do
        expect(ActionMailer::Base.deliveries).to be_empty
      end
    end
  end

  describe '#POST /api/v1/users/confirmation for an email change' do
    let(:user) { create(:user) }

    before do
      user.update!(email: 'new.email@fandex.fr')
      user.update!(confirmation_sent_at: 1.hour.ago)
      sign_in(user)
      post '/api/v1/users/confirmation'
    end

    it 'sends a new code to the new email of the signed in user' do
      expect(ActionMailer::Base.deliveries.last.to).to eq(['new.email@fandex.fr'])
    end
  end

  describe '#PUT /api/v1/users/confirmation for an email change' do
    let(:user) { create(:user) }
    let(:code) { last_confirmation_code }

    before do
      user.update!(email: 'new.email@fandex.fr')
      sign_in(user)
      put '/api/v1/users/confirmation', params: { user: { confirmation_code: code } }
    end

    context 'with the right code' do
      it_behaves_like 'successful status'

      it 'replaces the email with the new one' do
        expect(user.reload.email).to eq('new.email@fandex.fr')
      end

      it 'clears the pending email' do
        expect(json_response['unconfirmed_email']).to be_blank
      end
    end

    context 'with a wrong code' do
      let(:code) { last_confirmation_code == '000000' ? '111111' : '000000' }

      it_behaves_like 'unprocessable_entity status'

      it 'keeps the current email' do
        expect(user.reload.email).not_to eq('new.email@fandex.fr')
      end
    end
  end

  describe 'an email change confirmed by a visitor' do
    let(:user) { create(:user) }
    let!(:current_email) { user.email }

    before do
      user.update!(email: 'new.email@fandex.fr')
      put '/api/v1/users/confirmation',
          params: { user: { email: current_email, confirmation_code: last_confirmation_code } }
    end

    # Only the signed in user confirms their email change: a visitor could otherwise guess the code
    it_behaves_like 'unprocessable_entity status'

    it 'keeps the current email' do
      expect(user.reload.email).to eq(current_email)
    end

    it 'does not sign the visitor in' do
      get '/api/v1/users/me'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'a new code for an email change asked by a visitor' do
    let(:user) { create(:user) }

    before do
      user.update!(email: 'new.email@fandex.fr', confirmation_sent_at: 1.hour.ago)
      ActionMailer::Base.deliveries.clear
      post '/api/v1/users/confirmation', params: { user: { email: user.email } }
    end

    it 'does not send any email' do
      expect(ActionMailer::Base.deliveries).to be_empty
    end
  end

  describe '#DELETE /api/v1/users/confirmation' do
    context 'when signed in with a pending email change' do
      let(:user) { create(:user) }

      before do
        user.update!(email: 'new.email@fandex.fr')
        sign_in(user)
        delete '/api/v1/users/confirmation'
      end

      it_behaves_like 'no_content status'

      it 'cancels the email change' do
        expect(user.reload.unconfirmed_email).to be_nil
      end
    end

    context 'when not signed in' do
      before { delete '/api/v1/users/confirmation' }

      it_behaves_like 'unauthorized status'
    end
  end

  describe '#PUT /api/v1/users/confirmation' do
    let(:email) { user.email }
    let(:code) { last_confirmation_code }

    before do
      user
      put '/api/v1/users/confirmation', params: { user: { email: email, confirmation_code: code } }
    end

    context 'with the right code' do
      it_behaves_like 'successful status'

      it 'confirms the email' do
        expect(user.reload).to be_confirmed
      end

      it 'returns the private fields of the user' do
        expect(json_response['email']).to eq(user.email)
      end

      it 'signs the user in, so that they can carry on with their registration' do
        get '/api/v1/users/me'

        expect(json_response['username']).to eq(user.username)
      end
    end

    context 'with an email in another case' do
      let(:email) { user.email.upcase }

      it_behaves_like 'successful status'
    end

    context 'with a wrong code' do
      let(:code) { last_confirmation_code == '000000' ? '111111' : '000000' }

      it_behaves_like 'unprocessable_entity status'

      it 'returns the error message' do
        expect(json_response['errors']).to eq(['Le code est incorrect'])
      end

      it 'does not sign the user in' do
        get '/api/v1/users/me'

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'with an unknown email' do
      let(:email) { 'unknown@mail.com' }

      # Same error as a wrong code, so that registered emails are not disclosed
      it 'returns the invalid code error message' do
        expect(json_response['errors']).to eq(['Le code est incorrect'])
      end
    end

    context 'with an already confirmed email' do
      let(:user) { create(:user) }
      let(:code) { '123456' }

      it_behaves_like 'unprocessable_entity status'

      it 'does not sign the user in' do
        get '/api/v1/users/me'

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
