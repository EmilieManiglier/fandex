# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UserTerm do
  it 'has valid factory' do
    expect(build(:user_term)).to be_valid
  end

  describe 'unique validation' do
    let(:user) { create(:user) }
    let(:term) { create(:term) }

    it 'has unique term factory' do
      create(:user_term, user: user, term: term)
      expect(build(:user_term, user: user, term: term)).not_to be_valid
    end

    it 'has unique term by user factory' do
      create(:user_term, user: user, term: term)
      expect(build(:user_term, term: term)).to be_valid
    end
  end
end
