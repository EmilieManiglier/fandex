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

    it 'returns :invited when the invitation is pending' do
      user = valid_user
      user.invitation_token = 'invitation-token'
      expect(user.status).to eq(:invited)
    end

    it 'returns :unconfirmed when the email is not confirmed yet' do
      user = valid_user
      user.confirmed_at = nil
      expect(user.status).to eq(:unconfirmed)
    end
  end

  describe 'confirmation on sign up' do
    let!(:user) { create(:user, :unconfirmed) }

    it 'cannot sign in before confirming the email' do
      expect(user.active_for_authentication?).to be(false)
    end

    it 'sends the confirmation code by email' do
      expect(last_confirmation_code).to be_present
    end

    it 'stores only the digest of the code' do
      expect(user.confirmation_code_digest).not_to eq(last_confirmation_code)
    end
  end

  describe '#confirm_by_code' do
    let!(:user) { create(:user, :unconfirmed) }
    let(:code) { last_confirmation_code }

    context 'with the right code' do
      before { user.confirm_by_code(code) }

      it 'confirms the email' do
        expect(user.reload).to be_confirmed
      end

      it 'clears the code, so that it cannot be used again' do
        expect(user.reload.confirmation_code_digest).to be_nil
      end
    end

    context 'with a wrong code' do
      let(:wrong_code) { code == '000000' ? '111111' : '000000' }

      before { user.confirm_by_code(wrong_code) }

      it 'does not confirm the email' do
        expect(user.reload).not_to be_confirmed
      end

      it 'counts the failed attempt' do
        expect(user.reload.confirmation_attempts).to eq(1)
      end

      it 'has an invalid code error' do
        expect(user.errors.of_kind?(:confirmation_code, :invalid)).to be(true)
      end
    end

    context 'with a blank code' do
      it 'returns false' do
        expect(user.confirm_by_code('')).to be(false)
      end
    end

    context 'when the code has expired' do
      before do
        travel(User::CONFIRMATION_CODE_VALIDITY + 1.minute) { user.confirm_by_code(code) }
      end

      it 'has an expired code error' do
        expect(user.errors.of_kind?(:confirmation_code, :expired)).to be(true)
      end
    end

    context 'when too many wrong codes were typed' do
      before do
        user.update!(confirmation_attempts: User::CONFIRMATION_CODE_MAX_ATTEMPTS)
        user.confirm_by_code(code)
      end

      it 'refuses even the right code' do
        expect(user.reload).not_to be_confirmed
      end

      it 'has a too many attempts error' do
        expect(user.errors.of_kind?(:confirmation_code, :too_many_attempts)).to be(true)
      end
    end

    context 'when the email is already confirmed' do
      let(:user) { create(:user) }
      let(:code) { '123456' }

      before { user.confirm_by_code(code) }

      it 'has an already confirmed error' do
        expect(user.errors.of_kind?(:email, :already_confirmed)).to be(true)
      end
    end
  end

  describe 'email change' do
    let(:user) { create(:user) }
    let(:previous_email) { user.email }

    before do
      previous_email
      user.update!(email: 'new.email@fandex.fr')
    end

    it 'keeps the current email until the new one is confirmed' do
      expect(user.reload.email).to eq(previous_email)
    end

    it 'sends the code to the new email' do
      expect(ActionMailer::Base.deliveries.map(&:to)).to include(['new.email@fandex.fr'])
    end

    it 'notifies the current email' do
      expect(ActionMailer::Base.deliveries.map(&:to)).to include([previous_email])
    end

    it 'replaces the email once the code is confirmed' do
      user.confirm_by_code(last_confirmation_code)
      expect(user.reload.email).to eq('new.email@fandex.fr')
    end

    it 'refuses the code once the email change is cancelled' do
      code = last_confirmation_code
      user.cancel_email_change
      expect(user.confirm_by_code(code)).to be(false)
    end

    it 'refuses the new email when another user took it in the meantime' do
      code = last_confirmation_code
      create(:user, email: 'new.email@fandex.fr')
      expect(user.confirm_by_code(code)).to be(false)
    end
  end

  describe '#resend_confirmation_code' do
    let(:user) { create(:user, :unconfirmed) }
    let!(:first_code_digest) { user.confirmation_code_digest }

    context 'when the previous code was sent a few minutes ago' do
      before do
        user.update!(confirmation_sent_at: User::CONFIRMATION_CODE_RESEND_DELAY.ago - 1.second,
                     confirmation_attempts: 3)
        user.resend_confirmation_code
      end

      it 'replaces the previous code' do
        expect(user.reload.confirmation_code_digest).not_to eq(first_code_digest)
      end

      # Otherwise asking for a code every minute would allow unlimited guesses
      it 'keeps the failed attempts' do
        expect(user.reload.confirmation_attempts).to eq(3)
      end
    end

    context 'when the previous code was sent before the attempts window' do
      before do
        user.update!(confirmation_sent_at: User::CONFIRMATION_CODE_ATTEMPTS_WINDOW.ago - 1.second,
                     confirmation_attempts: User::CONFIRMATION_CODE_MAX_ATTEMPTS)
        user.resend_confirmation_code
      end

      it 'resets the failed attempts' do
        expect(user.reload.confirmation_attempts).to eq(0)
      end
    end

    context 'when the previous code was just sent' do
      it 'does not send another email' do
        expect { user.resend_confirmation_code }.not_to(change { ActionMailer::Base.deliveries.count })
      end
    end

    context 'when the email is already confirmed' do
      let(:user) { create(:user) }

      it 'does not send any email' do
        expect { user.resend_confirmation_code }.not_to(change { ActionMailer::Base.deliveries.count })
      end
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
