# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CommentReport do
  it 'is pending by default' do
    expect(build(:comment_report).status).to eq('pending')
  end

  it 'is valid with a published comment of another user' do
    expect(build(:comment_report)).to be_valid
  end

  it 'requires a known reason' do
    expect(build(:comment_report, reason: 'boring')).not_to be_valid
  end

  it 'limits the length of the message' do
    expect(build(:comment_report, message: 'a' * (CommentReport::MESSAGE_MAX_LENGTH + 1))).not_to be_valid
  end

  it 'cannot report a private comment' do
    expect(build(:comment_report, comment: create(:comment))).not_to be_valid
  end

  it 'cannot report an own comment' do
    comment = create(:comment, :published)

    expect(build(:comment_report, comment: comment, user: comment.user)).not_to be_valid
  end

  it 'cannot report the same comment twice' do
    report = create(:comment_report)

    expect(build(:comment_report, comment: report.comment, user: report.user)).not_to be_valid
  end
end
