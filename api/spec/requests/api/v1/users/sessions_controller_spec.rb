# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::SessionsController do
  describe '#POST /api/v1/users/sign_in' do
    let(:user) { create(:user) }
    let(:params) do
      {
        email: user.email,
        password: user.password
      }
    end

    before { post '/api/v1/users/sign_in', params: { user: params } }

    it_behaves_like 'created status'
  end
end
