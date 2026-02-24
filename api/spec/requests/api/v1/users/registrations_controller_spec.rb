# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::RegistrationsController do
  include_context 'with authenticated user'

  describe '#PUT /api/v1/users/profile' do
    before do
      put '/api/v1/users/profile', params: { user: params }
      user.reload
    end

    context 'with name updated' do
      let(:params) do
        {
          firstname: 'Updated firstname',
          lastname: 'Updated lastname',
          current_password: 'password'
        }
      end

      it 'has no content status code' do
        expect(response).to be_no_content
      end

      it_behaves_like 'no_content status'

      it 'updates user information' do
        user.reload
        expect(user.firstname).to eq('Updated firstname')
      end
    end

    context 'with password updated' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'new_password',
          current_password: 'password'
        }
      end

      it_behaves_like 'no_content status'
    end

    context 'with password error' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'old_password',
          current_password: 'password'
        }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'has password error' do
        expect(json_response['errors']).to have_key('password_confirmation')
      end
    end

    context 'when current_password is not sent' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'new_password'
        }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'has password error' do
        expect(json_response['errors']).to have_key('current_password')
      end
    end
  end
end
