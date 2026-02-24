# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AdminUser do
  it 'is not valid without attributes' do
    expect(described_class.new).not_to be_valid
  end

  it 'has valid factory' do
    expect(create(:admin_user)).to be_valid
  end
end
