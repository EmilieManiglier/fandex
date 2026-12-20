# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::InvitationsController do
  describe '#PUT /api/v1/users/invitations' do
    subject(:request) do
      put '/api/v1/users/invitations', params: {
        user: {
          email: user.email,
          invitation_token: user.raw_invitation_token,
          password: 'password',
          password_confirmation: 'password',
          terms_accepted: true
        }
      }
    end

    let(:user) do
      user = create(:user, email: 'user_to_invite@fandex.fr')
      user.skip_invitation = true
      user.terms = []
      user.invite!
      user
    end

    context 'when user successfully accept an invitation' do
      before { request }

      it_behaves_like 'successful status'

      it 'returns the status' do
        expect(json_response).to include_json(status: 'invitation_accepted')
      end
    end

    context 'when no terms are in effect yet' do
      before do
        Term.update_all(effective_at: 1.day.from_now) # rubocop:disable Rails/SkipsModelValidations
        request
      end

      it 'accepts the invitation' do
        expect(json_response).to include_json(status: 'invitation_accepted')
      end
    end
  end
end
