# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comment do
  it 'is private by default' do
    expect(build(:comment).visibility).to eq('private')
  end

  it 'requires content' do
    expect(build(:comment, content: '')).not_to be_valid
  end

  it 'allows multiple comments for the same user and work' do
    comment = create(:comment)

    expect(build(:comment, user: comment.user, work: comment.work)).to be_valid
  end
end
