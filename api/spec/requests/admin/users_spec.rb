# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Users' do
  let(:user) { create(:user) }

  before do
    user.update!(email: 'requested.email@fandex.fr')
    sign_in(create(:admin_user))
    put "/admin/users/#{user.id}", params: { user: { email: 'fixed.email@fandex.fr' } }, as: :html
  end

  # Admins fix the email right away, without waiting for the user to confirm it
  it 'changes the email without confirmation' do
    expect(user.reload.email).to eq('fixed.email@fandex.fr')
  end

  # Otherwise its code would later replace the email fixed by the admin
  it 'drops the email change requested by the user' do
    expect(user.reload.unconfirmed_email).to be_nil
  end
end
