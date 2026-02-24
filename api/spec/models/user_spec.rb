# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  let(:valid_user) {
    described_class.new(
      firstname: 'Kinoba',
      lastname: 'Tribe',
      email: 'tribe@fandex.fr',
      password: 'password'
    )
  }

  it 'is not valid without attributes' do
    expect(described_class.new).not_to be_valid
  end

  it 'has valid factory' do
    expect(create(:user)).to be_valid
  end

  describe '#full_name' do
    it 'returns full name' do
      expect(valid_user.full_name).to eq('Kinoba Tribe')
    end

    it 'returns full name as a string' do
      expect(valid_user.full_name).to be_a(String)
    end
  end

  describe '#status' do
    it 'returns :active when confirmed_at is present' do
      user = valid_user
      user.confirmed_at = DateTime.now
      expect(user.status).to eq(:active)
    end

    it 'returns :invited when confirmed_at is nil' do
      user = valid_user
      user.confirmed_at = nil
      expect(user.status).to eq(:invited)
    end
  end
end
