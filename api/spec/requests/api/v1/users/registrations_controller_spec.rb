# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::Users::RegistrationsController do
  include_context 'with authenticated user'

  describe '#POST /api/v1/users/sign_up' do
    let(:latest_term) { create(:term, version: '2', effective_at: Time.zone.now) }
    let(:username) { 'new_user' }
    let(:terms_accepted) { true }

    before do
      sign_out(user)
      latest_term
      post '/api/v1/users/sign_up', params: {
        user: {
          email: 'new_user@fandex.fr',
          username: username,
          password: 'password',
          password_confirmation: 'password',
          terms_accepted: terms_accepted
        }
      }
    end

    it 'associates the latest effective terms with the new user' do
      registered_user = User.find_by(username: username)

      expect(registered_user.terms).to include(latest_term)
    end

    it_behaves_like 'created status'

    # The response must not differ from the one of a registered email
    it 'does not return the new user' do
      expect(response.body).to be_empty
    end

    it 'does not sign the new user in before they confirm their email' do
      get '/api/v1/users/me'

      expect(response).to have_http_status(:unauthorized)
    end

    it 'sends the confirmation code to the new user' do
      expect(ActionMailer::Base.deliveries.last.to).to eq(['new_user@fandex.fr'])
    end

    it 'leaves the email unconfirmed' do
      expect(User.find_by(username: username)).not_to be_confirmed
    end

    context 'with a username longer than 30 characters' do
      let(:username) { 'a' * 31 }

      it 'has a username error' do
        expect(json_response['errors']).to have_key('username')
      end
    end

    context 'with a username containing special characters' do
      let(:username) { 'Janamaru & all' }

      it 'creates the user with this username' do
        expect(User.find_by(username: username)).to be_present
      end
    end

    context 'when no terms are in effect yet' do
      # Every term, the accepted one of the signed out user included, takes effect later (skipping the rule
      # that freezes accepted versions)
      let(:latest_term) { Term.update_all(effective_at: 1.day.from_now) } # rubocop:disable Rails/SkipsModelValidations

      it 'creates the user' do
        expect(User.find_by(username: username)).to be_present
      end

      it 'associates no terms with the new user' do
        expect(User.find_by(username: username).terms).to be_empty
      end
    end

    context 'when the terms are not accepted' do
      let(:terms_accepted) { false }

      it 'has a terms error' do
        expect(json_response['errors']).to have_key('terms_accepted')
      end
    end

    context 'when the terms are not accepted and no terms are in effect yet' do
      let(:terms_accepted) { false }
      let(:latest_term) { Term.update_all(effective_at: 1.day.from_now) } # rubocop:disable Rails/SkipsModelValidations

      it 'creates the user' do
        expect(User.find_by(username: username)).to be_present
      end
    end

    context 'with a username made of emoji only' do
      let(:username) { '🐳🌊✨' }

      it 'has a username error' do
        expect(json_response['errors']).to have_key('username')
      end
    end
  end

  describe '#POST /api/v1/users/sign_up with a registered email' do
    let(:owner) { create(:user) }
    let(:username) { 'new_user' }
    let(:email) { owner.email }

    before do
      sign_out(user)
      owner.update!(confirmation_sent_at: 1.hour.ago)
      ActionMailer::Base.deliveries.clear
      post '/api/v1/users/sign_up', params: {
        user: { email: email.upcase, username: username, password: 'password', password_confirmation: 'password',
                terms_accepted: true }
      }
    end

    # Same response as a new email, so that registered emails are not disclosed
    it_behaves_like 'created status'

    it 'does not create another account' do
      expect(User.where(email: owner.email).count).to eq(1)
    end

    it 'tells the owner of the account' do
      expect(ActionMailer::Base.deliveries.last.subject).to end_with('Vous avez déjà un compte Fandex')
    end

    it 'tells the owner only once an hour, so that their mailbox cannot be flooded' do
      post '/api/v1/users/sign_up', params: {
        user: { email: email, username: 'other_user', password: 'password', password_confirmation: 'password',
                terms_accepted: true }
      }

      expect(ActionMailer::Base.deliveries.count).to eq(1)
    end

    context 'when the account is not confirmed yet' do
      let(:owner) { create(:user, :unconfirmed) }

      # Its owner may be signing up again: they get a new code
      it 'sends a new confirmation code' do
        expect(ActionMailer::Base.deliveries.last.subject).to end_with('Votre code de vérification')
      end
    end

    context 'with another invalid field' do
      let(:username) { 'x' }

      it_behaves_like 'unprocessable_entity status'

      it 'does not disclose that the email is registered' do
        expect(json_response['errors']).not_to have_key('email')
      end
    end
  end

  # The password change invalidates the remember cookies, the current device is remembered again
  describe '#PUT /api/v1/users/profile with a password updated on a remembered session' do
    before do
      sign_out(user)
      post '/api/v1/users/sign_in', params: { user: { email: user.email, password: 'password', remember_me: true } }
      put '/api/v1/users/profile',
          params: { user: { password: 'new_password', password_confirmation: 'new_password',
                            current_password: 'password' } },
          headers: { 'X-CSRF-Token' => cookies['_fandex_csrf_token'] }
      travel 2.days
      get '/api/v1/users/me'
    end

    it 'keeps the user signed in once the session has expired' do
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#PUT /api/v1/users/profile' do
    before do
      request_format = params[:avatar_image].present? ? :multipart : :json
      put '/api/v1/users/profile', params: { user: params }, as: request_format
      user.reload
    end

    context 'with username updated' do
      let(:params) do
        {
          username: 'Updated username',
          current_password: 'password'
        }
      end

      it 'has no content status code' do
        expect(response).to be_no_content
      end

      it_behaves_like 'no_content status'

      it 'updates user information' do
        user.reload
        expect(user.username).to eq('Updated username')
      end
    end

    context 'with a username ending with a space' do
      let(:params) { { username: 'Updated username ' } }

      it 'has a username error' do
        expect(json_response['errors']).to have_key('username')
      end
    end

    context 'with password updated' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'new_password',
          current_password: 'password'
        }
      end

      it_behaves_like 'no_content status'
    end

    context 'with password error' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'old_password',
          current_password: 'password'
        }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'has password error' do
        expect(json_response['errors']).to have_key('password_confirmation')
      end
    end

    context 'when current_password is not sent' do
      let(:params) do
        {
          password: 'new_password',
          password_confirmation: 'new_password'
        }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'has password error' do
        expect(json_response['errors']).to have_key('current_password')
      end
    end

    context 'with profile information updated' do
      let(:params) do
        {
          firstname: 'Jane',
          lastname: 'Doe'
        }
      end

      it_behaves_like 'no_content status'

      it 'updates the firstname without requiring the current password' do
        expect(user.firstname).to eq('Jane')
      end

      it 'updates the lastname without requiring the current password' do
        expect(user.lastname).to eq('Doe')
      end
    end

    context 'with email updated' do
      let(:params) { { email: 'jane.doe@fandex.fr' } }

      it_behaves_like 'no_content status'

      it 'keeps the current email until the new one is confirmed' do
        expect(user.email).to start_with('people')
      end

      it 'stores the new email, waiting for its confirmation' do
        expect(user.unconfirmed_email).to eq('jane.doe@fandex.fr')
      end

      it 'sends the confirmation code to the new email' do
        expect(ActionMailer::Base.deliveries.map(&:to)).to include(['jane.doe@fandex.fr'])
      end

      it 'notifies the current email, so that an unexpected change can be cancelled' do
        subjects = ActionMailer::Base.deliveries.map(&:subject)

        expect(subjects).to include(end_with('Demande de changement de votre adresse email'))
      end

      it 'returns when the code was sent, so that the front app waits before another one' do
        get '/api/v1/users/me'

        expect(json_response['confirmation_sent_at']).to be_present
      end

      it 'keeps the user signed in' do
        get '/api/v1/users/me'

        expect(json_response['unconfirmed_email']).to eq('jane.doe@fandex.fr')
      end
    end

    context 'with an email already used by another user' do
      let(:params) { { email: create(:user).email } }

      it_behaves_like 'unprocessable_entity status'
    end

    context 'with real name published' do
      let(:params) { { show_real_name: true } }

      it_behaves_like 'no_content status'

      it 'publishes the real name without requiring the current password' do
        expect(user.show_real_name).to be(true)
      end
    end

    context 'with release emails turned off' do
      let(:params) { { release_email_notifications: false } }

      it_behaves_like 'no_content status'

      it 'turns the release emails off without requiring the current password' do
        expect(user.release_email_notifications).to be(false)
      end
    end

    context 'with hidden content updated' do
      let(:params) { { hidden_content: { movie: ['ko', 'ja'], book: ['fr'] } } }

      it_behaves_like 'no_content status'

      it 'updates the hidden content without requiring the current password, ignoring unknown work types' do
        expect(user.hidden_content).to eq({ 'movie' => ['ja', 'ko'] })
      end
    end

    context 'with hidden content cleared' do
      let(:user) { create(:user, hidden_content: { movie: ['ko'] }) }
      let(:params) { { hidden_content: {} } }

      it 'shows all the content again' do
        expect(user.hidden_content).to eq({})
      end
    end

    context 'with an unknown hidden language' do
      let(:params) { { hidden_content: { movie: ['de'] } } }

      it_behaves_like 'unprocessable_entity status'
    end

    context 'with every content hidden' do
      let(:params) { { hidden_content: Work.work_types.keys.index_with { Work::CONTENT_LANGUAGES } } }

      it 'has a hidden content error' do
        expect(json_response['errors']).to have_key('hidden_content')
      end
    end

    context 'with avatar_image updated' do
      let(:params) do
        {
          avatar_image: fixture_file_upload('test_image.png', 'image/png')
        }
      end

      it_behaves_like 'no_content status'

      it 'attaches the avatar image' do
        expect(user.avatar_image).to be_attached
      end
    end

    context 'with a DiceBear avatar chosen' do
      let(:params) { { avatar_options: { eyes_variant: 'variant02', background_color: 'f59e0b' } } }

      it_behaves_like 'no_content status'

      it 'stores the avatar options without requiring the current password' do
        expect(user.avatar_options).to eq({ 'eyes_variant' => 'variant02', 'background_color' => 'f59e0b' })
      end
    end

    context 'with an unknown DiceBear avatar' do
      let(:params) { { avatar_options: { eyes_variant: 'variant42', background_color: 'f59e0b' } } }

      it 'has an avatar options error' do
        expect(json_response['errors']).to have_key('avatar_options')
      end
    end

    context 'with the DiceBear avatar removed' do
      let(:user) { create(:user, avatar_options: { eyes_variant: 'variant02', background_color: 'f59e0b' }) }
      let(:params) { { avatar_options: nil } }

      it 'removes the avatar options' do
        expect(user.avatar_options).to be_nil
      end
    end
  end

  describe '#DELETE /api/v1/users' do
    let!(:user) { create(:user) }
    let(:current_password) { user.password }

    context 'when not authenticated' do
      before do
        sign_out(:user)
        delete '/api/v1/users', params: { user: { current_password: current_password } }
      end

      it_behaves_like 'unauthorized status'
    end

    context 'with the password' do
      before { delete '/api/v1/users', params: { user: { current_password: current_password } } }

      it_behaves_like 'no_content status'

      it 'deletes the account' do
        expect(User.exists?(user.id)).to be(false)
      end

      it 'confirms the deletion by email' do
        expect(ActionMailer::Base.deliveries.last.subject).to end_with('Votre compte Fandex a été supprimé')
      end

      it 'signs the user out' do
        get '/api/v1/users/me'
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'with a wrong password' do
      let(:current_password) { 'wrong' }

      before { delete '/api/v1/users', params: { user: { current_password: current_password } } }

      it_behaves_like 'unprocessable_entity status'

      it 'keeps the account' do
        expect(User.exists?(user.id)).to be(true)
      end

      it 'returns the password error' do
        expect(json_response['errors'].keys).to eq(['current_password'])
      end
    end

    context 'when the account cannot be deleted' do
      before do
        # rubocop:disable-next RSpec/AnyInstance
        allow_any_instance_of(User).to receive(:destroy!).and_raise(ActiveRecord::RecordNotDestroyed)
        delete '/api/v1/users', params: { user: { current_password: current_password } }
      end

      it_behaves_like 'unprocessable_entity status'

      it 'keeps the user signed in' do
        get '/api/v1/users/me'
        expect(response).to have_http_status(:ok)
      end
    end

    context 'without password' do
      before { delete '/api/v1/users' }

      it_behaves_like 'unprocessable_entity status'

      it 'keeps the account' do
        expect(User.exists?(user.id)).to be(true)
      end
    end
  end

  describe '#GET /api/v1/users/check_username' do
    context 'when username is available' do
      let(:username) { 'available_username' }

      before { get '/api/v1/users/check_username', params: { username: username } }

      it 'returns available: true' do
        expect(json_response['available']).to be true
      end

      it_behaves_like 'successful status'
    end

    context 'when username is already taken' do
      let(:username) { user.username }

      before { get '/api/v1/users/check_username', params: { username: username } }

      it 'returns available: false' do
        expect(json_response['available']).to be false
      end

      it_behaves_like 'successful status'
    end

    context 'when username contains special characters' do
      before do
        user.update!(username: 'Janamaru & all')
        get '/api/v1/users/check_username', params: { username: 'Janamaru & all' }
      end

      it 'finds the taken username' do
        expect(json_response['available']).to be false
      end
    end

    context 'when username is already taken with surrounding spaces' do
      let(:username) { "  #{user.username}  " }

      before { get '/api/v1/users/check_username', params: { username: username } }

      it 'returns available: false' do
        expect(json_response['available']).to be false
      end

      it_behaves_like 'successful status'
    end
  end
end
