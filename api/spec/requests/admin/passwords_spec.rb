# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Passwords' do
  let(:admin_user) { create(:admin_user) }

  before { ActionMailer::Base.deliveries.clear }

  describe 'GET /admin/login' do
    before { get '/admin/login', as: :html }

    it 'displays the forgot password link' do
      expect(response.body).to include('/admin/password/new')
    end
  end

  describe 'POST /admin/password' do
    before { post '/admin/password', params: { admin_user: { email: admin_user.email } }, as: :html }

    it 'redirects to the login page' do
      expect(response).to redirect_to('/admin/login')
    end

    it 'sends the reset password email' do
      expect(ActionMailer::Base.deliveries.last.to).to eq([admin_user.email])
    end

    it 'creates a reset password token' do
      expect(admin_user.reload.reset_password_token).not_to be_nil
    end
  end

  describe 'PUT /admin/password' do
    let(:token) { admin_user.send_reset_password_instructions }

    before do
      put '/admin/password',
          params: { admin_user: { reset_password_token: token, password: 'new_password',
                                  password_confirmation: 'new_password' } },
          as: :html
    end

    it 'updates the password' do
      expect(admin_user.reload.valid_password?('new_password')).to be(true)
    end
  end
end
