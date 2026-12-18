# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  let(:valid_user) {
    described_class.new(
      firstname: 'User',
      lastname: 'Test',
      username: 'user_test',
      email: 'user@fandex.fr',
      password: 'password'
    )
  }

  it 'is not valid without attributes' do
    expect(described_class.new).not_to be_valid
  end

  it 'has valid factory' do
    expect(create(:user)).to be_valid
  end

  describe 'username' do
    it 'is required' do
      user = valid_user
      user.username = nil
      expect(user).not_to be_valid
    end

    it 'is unique' do
      create(:user, username: 'unique_username')
      user = valid_user
      user.username = 'unique_username'
      expect(user).not_to be_valid
    end
  end

  describe 'default lists' do
    let(:user) { create(:user) }

    it 'creates the default lists after creation' do
      expect(user.lists.default_lists.pluck(:slug)).to contain_exactly('favorites', 'to-watch', 'watched')
    end

    it 'creates the default lists as private' do
      expect(user.lists.default_lists.pluck(:is_public)).to all(be false)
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

  it 'never discloses the email when rendered without an explicit view' do
    expect(JSON.parse(create(:user).to_json)).not_to have_key('email')
  end

  it 'keeps the real name private by default' do
    expect(valid_user.show_real_name).to be(false)
  end

  describe 'hidden_content' do
    let(:user) { valid_user }

    it 'is empty by default' do
      expect(user.hidden_content).to eq({})
    end

    it 'drops the work types without hidden language' do
      user.hidden_content = { movie: ['ko'], serie: [] }
      expect(user.hidden_content).to eq({ 'movie' => ['ko'] })
    end

    it 'removes duplicated languages' do
      user.hidden_content = { 'movie' => ['ko', 'ja', 'ko'] }
      expect(user.hidden_content).to eq({ 'movie' => ['ja', 'ko'] })
    end

    it 'is valid with known work types and languages' do
      user.hidden_content = { 'movie' => ['ko'], 'manhwa' => Work::CONTENT_LANGUAGES }
      expect(user).to be_valid
    end

    it 'is invalid with an unknown work type' do
      user.hidden_content = { 'book' => ['fr'] }
      expect(user).not_to be_valid
    end

    it 'is invalid with an unknown language' do
      user.hidden_content = { 'movie' => ['de'] }
      expect(user).not_to be_valid
    end

    it 'is invalid when every content is hidden' do
      user.hidden_content = Work.work_types.keys.index_with { Work::CONTENT_LANGUAGES }
      expect(user).not_to be_valid
    end
  end

  describe 'avatar_image' do
    it 'is valid when attached with an image under 2MB' do
      user = valid_user
      user.avatar_image.attach(
        io: StringIO.new('avatar'), filename: 'avatar.jpg', content_type: 'image/jpeg'
      )
      expect(user).to be_valid
    end

    it 'is invalid when the content type is not an image' do
      user = valid_user
      user.avatar_image.attach(
        io: StringIO.new('avatar'), filename: 'avatar.pdf', content_type: 'application/pdf'
      )
      expect(user).not_to be_valid
    end

    it 'is invalid when the file exceeds 2MB' do
      user = valid_user
      user.avatar_image.attach(
        io: StringIO.new('a' * (described_class::MAX_AVATAR_SIZE + 1)), filename: 'avatar.jpg', content_type: 'image/jpeg'
      )
      expect(user).not_to be_valid
    end
  end
end
