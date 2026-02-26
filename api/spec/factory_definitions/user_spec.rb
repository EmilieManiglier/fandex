# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  let(:valid_user) {
    described_class.new(
      firstname: 'Dev',
      lastname: 'User',
      username: 'dev_user',
      email: 'dev@fandex.fr',
      password: 'password'
    )
  }

  it 'has valid factory' do
    expect(create(:user)).to be_valid
  end
end
