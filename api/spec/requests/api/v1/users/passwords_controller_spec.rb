# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::PasswordsController do
  describe '#POST /api/v1/users/password' do
    let(:user) { create(:user) }
    let(:params) do
      {
        email: user.email
      }
    end

    before { post '/api/v1/users/password', params: { user: params } }

    it_behaves_like 'created status'

    it 'creates reset_password_token' do
      user.reload
      expect(user.reset_password_token).not_to be_nil
    end

    it 'sends the user an email' do
      expect(Devise::Mailer.deliveries.count).to eq(1)
    end
  end

  describe '#POST /api/v1/users/password with an unknown email' do
    before do
      ActionMailer::Base.deliveries.clear
      post '/api/v1/users/password', params: { user: { email: 'unknown@mail.com' } }
    end

    # Same response as a known email, so that registered emails are not disclosed
    it_behaves_like 'created status'

    it 'does not send any email' do
      expect(Devise::Mailer.deliveries.count).to eq(0)
    end
  end

  describe '#PUT /api/v1/users/password' do
    let(:user) { create(:user) }
    let(:token) { user.send_reset_password_instructions }
    let(:params) do
      {
        reset_password_token: token,
        password: 'new_password',
        password_confirmation: 'new_password'
      }
    end

    before { put '/api/v1/users/password', params: { user: params } }

    it_behaves_like 'no_content status'

    it 'sets password token to nil' do
      user.reload
      expect(user.reset_password_token).to be_nil
    end
  end
end
