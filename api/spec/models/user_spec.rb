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

    it 'is valid with 30 characters' do
      user = valid_user
      user.username = 'a' * 30
      expect(user).to be_valid
    end

    it 'is invalid with more than 30 characters' do
      user = valid_user
      user.username = 'a' * 31
      expect(user).not_to be_valid
    end

    it 'is invalid with less than 3 characters' do
      user = valid_user
      user.username = 'ab'
      expect(user).not_to be_valid
    end

    it 'is invalid when made of spaces only' do
      user = valid_user
      user.username = '     '
      expect(user).not_to be_valid
    end

    it 'is invalid when starting with a space' do
      user = valid_user
      user.username = ' user_test'
      expect(user).not_to be_valid
    end

    it 'is invalid when ending with a non-breaking space' do
      user = valid_user
      user.username = "user_test\u00A0"
      expect(user).not_to be_valid
    end

    it 'is valid with spaces inside' do
      user = valid_user
      user.username = 'user test'
      expect(user).to be_valid
    end

    it 'is invalid when made of emoji only' do
      user = valid_user
      user.username = '🐳🌊✨'
      expect(user).not_to be_valid
    end

    it 'is valid with emoji next to letters' do
      user = valid_user
      user.username = 'Waza 🐝'
      expect(user).to be_valid
    end

    it 'is valid with non-latin letters' do
      user = valid_user
      user.username = 'タルタリヤ'
      expect(user).to be_valid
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

    it 'returns :suspended when an admin suspended the account' do
      user = valid_user
      user.suspended_at = Time.current
      expect(user.status).to eq(:suspended)
    end
  end

  describe 'suspension' do
    let(:user) { create(:user) }

    it 'cannot sign in once suspended' do
      user.suspend!
      expect(user.active_for_authentication?).to be(false)
    end

    it 'gives the suspended reason to Devise' do
      user.suspend!
      expect(user.inactive_message).to eq(:suspended)
    end

    it 'keeps the first suspension date when suspended again' do
      user.update!(suspended_at: 2.days.ago.round)
      expect { user.suspend! }.not_to(change { user.reload.suspended_at })
    end

    it 'tells the user by email, with the comment of the admin' do
      user.suspend!(comment: 'Comportement abusif')
      expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).to include('Comportement abusif')
    end

    it 'suspends an account whose profile is no longer valid' do
      user.update_column(:username, 'ab') # rubocop:disable Rails/SkipsModelValidations
      user.suspend!
      expect(user.reload).to be_suspended
    end

    it 'limits the length of the comment of the admin' do
      user.suspend!(comment: 'a' * 3000)
      expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).not_to include('a' * 2001)
    end

    it 'does not send the email again when already suspended' do
      user.suspend!
      expect { user.suspend! }.not_to(change { ActionMailer::Base.deliveries.count })
    end

    it 'tells the user by email once reactivated' do
      user.suspend!
      user.reactivate!
      expect(ActionMailer::Base.deliveries.last.subject).to end_with('Votre compte Fandex a été réactivé')
    end

    it 'does not send the email when reactivating an active account' do
      expect { user.reactivate! }.not_to(change { ActionMailer::Base.deliveries.count })
    end

    it 'can sign in again once reactivated' do
      user.suspend!
      user.reactivate!
      expect(user.active_for_authentication?).to be(true)
    end
  end

  describe '#delete_account!' do
    let!(:user) { create(:user) }

    it 'deletes the user' do
      expect { user.delete_account! }.to change(described_class, :count).by(-1)
    end

    it 'tells the user by email' do
      user.delete_account!
      expect(ActionMailer::Base.deliveries.last.to).to eq([user.email])
    end

    it 'recalculates the global rating of the works rated by the user' do
      work = create(:work_rating, user: user, score: 8).work
      create(:work_rating, work: work, score: 4)
      user.delete_account!
      expect(work.reload.global_rating).to eq(4)
    end

    context 'with accepted terms' do
      let(:acceptance) { user.user_terms.first }

      before do
        acceptance.update!(created_at: Time.utc(2026, 3, 14, 15, 9, 26))
        user.delete_account!
      end

      it 'keeps the acceptances anonymized' do
        expect(acceptance.reload.user_id).to be_nil
      end

      it 'keeps only the day of the acceptance' do
        expect(acceptance.reload.created_at).to eq(Time.utc(2026, 3, 14))
      end

      it 'keeps the number of acceptances of the term' do
        expect(acceptance.term.reload.user_terms_count).to eq(1)
      end
    end

    it 'sends the comment of the admin' do
      user.delete_account!(comment: 'Compte en double')
      expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).to include('Compte en double')
    end
  end

  describe '#close_account!' do
    let!(:user) { create(:user) }

    it 'deletes the user' do
      expect { user.close_account! }.to change(described_class, :count).by(-1)
    end

    it 'confirms the deletion by email' do
      user.close_account!
      expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).to include("Comme vous l'avez demandé")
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

  describe 'avatar_options' do
    let(:avatar_options) { { eyes_variant: 'variant03', background_color: '7C3AED' } }

    it 'is valid with a known eyes variant and background color' do
      user = valid_user
      user.avatar_options = avatar_options
      expect(user).to be_valid
    end

    it 'drops unknown options and downcases the values' do
      user = valid_user
      user.avatar_options = avatar_options.merge(seed: 'other')
      expect(user.avatar_options).to eq(
        { 'eyes_variant' => 'variant03', 'background_color' => '7c3aed' }
      )
    end

    it 'stores empty options as no DiceBear avatar' do
      user = valid_user
      user.avatar_options = {}
      expect(user.avatar_options).to be_nil
    end

    it 'is invalid with an unknown eyes variant' do
      user = valid_user
      user.avatar_options = avatar_options.merge(eyes_variant: 'variant09')
      expect(user).not_to be_valid
    end

    it 'is invalid with a background color which is not an hexadecimal color' do
      user = valid_user
      user.avatar_options = avatar_options.merge(background_color: 'red')
      expect(user).not_to be_valid
    end

    it 'is invalid when an option is missing' do
      user = valid_user
      user.avatar_options = avatar_options.except(:background_color)
      expect(user).not_to be_valid
    end
  end

  describe '#avatar_url' do
    let(:avatar_options) { { eyes_variant: 'variant03', background_color: '7c3aed' } }
    let(:user) { create(:user, username: 'Waza Bee', avatar_options: avatar_options) }

    it 'builds the DiceBear avatar URL from the options and the username' do
      expect(user.avatar_url).to eq(
        "#{ENV.fetch('WEB_BASE_URL')}/avatars/initial-face.svg" \
        '?backgroundColor=7c3aed&eyesVariant=variant03&seed=Waza+Bee'
      )
    end

    it 'prefers the uploaded image' do
      user.avatar_image.attach(io: StringIO.new('avatar'), filename: 'avatar.png', content_type: 'image/png')
      expect(user.avatar_url).to include('/rails/active_storage/blobs/')
    end

    it 'falls back on the legacy avatar' do
      user.update!(avatar_options: nil, avatar: 'https://example.com/avatar.png')
      expect(user.avatar_url).to eq('https://example.com/avatar.png')
    end
  end

  describe 'single avatar' do
    let(:avatar_options) { { eyes_variant: 'variant03', background_color: '7c3aed' } }
    let(:image) { { io: StringIO.new('avatar'), filename: 'avatar.png', content_type: 'image/png' } }

    it 'removes the DiceBear avatar when an image is uploaded' do
      user = create(:user, avatar_options: avatar_options)
      user.update!(avatar_image: image)
      expect(user.reload.avatar_options).to be_nil
    end

    it 'removes the uploaded image when a DiceBear avatar is chosen' do
      user = create(:user, avatar_image: image)
      user.update!(avatar_options: avatar_options)
      expect(user.reload.avatar_image).not_to be_attached
    end
  end

  describe '#track_visit!' do
    let(:user) { create(:user) }

    it 'stores the time of the visit' do
      freeze_time
      user.track_visit!
      expect(user.reload.last_seen_at).to eq(Time.current)
    end

    it 'keeps a visit stored less than an hour ago' do
      user.update!(last_seen_at: 30.minutes.ago.change(usec: 0))
      expect { user.track_visit! }.not_to(change { user.reload.last_seen_at })
    end

    it 'replaces a visit stored more than an hour ago' do
      user.update!(last_seen_at: 2.hours.ago)
      expect { user.track_visit! }.to(change { user.reload.last_seen_at })
    end
  end

  describe '#inactive_since?' do
    it 'is true without recent activity' do
      user = build(:user, created_at: 2.months.ago, last_seen_at: 1.month.ago)
      expect(user.inactive_since?(2.weeks.ago)).to be(true)
    end

    it 'is false after a recent sign in' do
      user = build(:user, created_at: 2.months.ago, last_seen_at: 1.month.ago, current_sign_in_at: 1.day.ago)
      expect(user.inactive_since?(2.weeks.ago)).to be(false)
    end
  end

  describe '.inactive_since' do
    let!(:recent_visitor) { create(:user, last_seen_at: 1.day.ago) }
    let!(:old_visitor) { create(:user, created_at: 2.months.ago, last_seen_at: 1.month.ago) }
    let!(:old_sign_in) { create(:user, created_at: 2.months.ago, current_sign_in_at: 1.month.ago) }

    it 'lists the users without recent visit' do
      expect(described_class.inactive_since(2.weeks.ago)).to contain_exactly(old_visitor, old_sign_in)
    end

    it 'leaves out the users who signed in since their last visit' do
      user = create(:user, created_at: 2.months.ago, last_seen_at: 1.month.ago, current_sign_in_at: 1.day.ago)
      expect(described_class.inactive_since(2.weeks.ago)).not_to include(user)
    end

    it 'leaves out the users who just signed up' do
      expect(described_class.inactive_since(2.weeks.ago)).not_to include(recent_visitor)
    end
  end
end
