# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comment do
  it 'is private by default' do
    expect(build(:comment).visibility).to eq('private')
  end

  it 'is not a spoiler by default' do
    expect(build(:comment).spoiler).to be(false)
  end

  it 'requires content' do
    expect(build(:comment, content: '')).not_to be_valid
  end

  it 'rejects an unknown visibility' do
    expect(build(:comment, visibility: 'friends')).not_to be_valid
  end

  it 'allows multiple comments for the same user and work' do
    comment = create(:comment)

    expect(build(:comment, user: comment.user, work: comment.work)).to be_valid
  end

  it 'cannot be published again once moderated' do
    comment = create(:comment, moderated_at: Time.current)

    expect(comment.update(visibility: 'public')).to be(false)
  end

  describe '.visible_to' do
    let(:user) { create(:user) }
    let!(:published_comment) { create(:comment, :published) }
    let!(:own_private_comment) { create(:comment, user: user) }

    before { create(:comment) }

    it 'returns the published comments and the private notes of the user' do
      expect(described_class.visible_to(user)).to contain_exactly(published_comment, own_private_comment)
    end

    it 'returns only the published comments without a user' do
      expect(described_class.visible_to(nil)).to contain_exactly(published_comment)
    end
  end

  describe '#moderate!' do
    let(:comment) { create(:comment, :published) }
    let!(:report) { create(:comment_report, comment: comment) }

    before do
      ActionMailer::Base.deliveries.clear
      comment.moderate!(reason: 'spoiler', comment: 'Merci de masquer la fin.')
    end

    it 'makes the comment private' do
      expect(comment.reload.visibility).to eq('private')
    end

    it 'records when the comment was moderated' do
      expect(comment.reload.moderated_at).to be_present
    end

    it 'resolves the pending reports' do
      expect(report.reload.status).to eq('resolved')
    end

    it 'tells the author by email' do
      expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[comment.user.email]])
    end

    it 'tells the author only once when moderated again' do
      comment.moderate!(reason: 'spam')
      expect(ActionMailer::Base.deliveries.size).to eq(1)
    end
  end

  it 'turns its rich text into plain text, one line per paragraph' do
    comment = build(:comment, content: '<p>First <strong>line</strong></p><p>Second<br>line</p>')

    expect(comment.plain_content).to eq("First line\nSecond\nline")
  end

  it 'deletes its reports when its author deletes their account' do
    report = create(:comment_report)
    report.comment.user.destroy!

    expect(CommentReport.exists?(report.id)).to be(false)
  end
end
