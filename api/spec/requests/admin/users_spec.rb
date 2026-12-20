# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Users' do
  let(:user) { create(:user) }
  let(:last_mail_text) { ActionMailer::Base.deliveries.last.text_part.body.decoded }

  before { sign_in(create(:admin_user)) }

  describe 'GET /admin/users' do
    before do
      user
      get '/admin/users', as: :html
    end

    it 'shows the modal asking for a comment before suspending the selected accounts' do
      expect(response.body).to include('batch-suspend-users-modal')
    end
  end

  describe 'GET /admin/users/:id' do
    before { get "/admin/users/#{user.id}", as: :html }

    it 'shows the modal asking for a comment before deleting the account' do
      expect(response.body).to include('destroy-user-modal')
    end
  end

  describe 'PUT /admin/users/:id' do
    before do
      user.update!(email: 'requested.email@fandex.fr')
      put "/admin/users/#{user.id}", params: { user: { email: 'fixed.email@fandex.fr' } }, as: :html
    end

    # Admins fix the email right away, without waiting for the user to confirm it
    it 'changes the email without confirmation' do
      expect(user.reload.email).to eq('fixed.email@fandex.fr')
    end

    # Otherwise its code would later replace the email fixed by the admin
    it 'drops the email change requested by the user' do
      expect(user.reload.unconfirmed_email).to be_nil
    end
  end

  describe 'PUT /admin/users/:id/suspend' do
    before { put "/admin/users/#{user.id}/suspend", params: { comment: 'Comportement abusif' }, as: :html }

    it 'suspends the user' do
      expect(user.reload).to be_suspended
    end

    it 'sends the comment to the user by email' do
      expect(last_mail_text).to include('Comportement abusif')
    end

    it 'redirects to the user page' do
      expect(response).to redirect_to("/admin/users/#{user.id}")
    end
  end

  describe 'PUT /admin/users/:id/reactivate' do
    let(:user) { create(:user, :suspended) }

    before { put "/admin/users/#{user.id}/reactivate", as: :html }

    it 'reactivates the user' do
      expect(user.reload).not_to be_suspended
    end

    it 'tells the user by email' do
      expect(ActionMailer::Base.deliveries.last.to).to eq([user.email])
    end
  end

  describe 'DELETE /admin/users/:id' do
    before do
      create(:comment, user: user)
      delete "/admin/users/#{user.id}", params: { comment: 'Compte en double' }, as: :html
    end

    it 'deletes the user' do
      expect(User.exists?(user.id)).to be(false)
    end

    it 'deletes the data of the user' do
      expect(Comment.where(user_id: user.id)).to be_empty
    end

    it 'sends the comment to the user by email' do
      expect(last_mail_text).to include('Compte en double')
    end
  end

  describe 'POST /admin/users/batch_action' do
    let(:other_user) { create(:user) }
    let(:inputs) { { comment: 'Comptes frauduleux' }.to_json }

    context 'when suspending' do
      before do
        post '/admin/users/batch_action',
             params: {
               batch_action: 'suspend', collection_selection: [user.id, other_user.id], batch_action_inputs: inputs
             },
             as: :html
      end

      it 'suspends the selected users' do
        expect(User.suspended).to contain_exactly(user, other_user)
      end

      it 'sends the comment to each user by email' do
        expect(ActionMailer::Base.deliveries.last(2).map(&:to).flatten).to contain_exactly(user.email, other_user.email)
      end
    end

    context 'when an account cannot be processed' do
      before do
        # rubocop:disable-next RSpec/AnyInstance
        allow_any_instance_of(User).to receive(:delete_account!).and_wrap_original do |method, **options|
          raise ActiveRecord::RecordNotDestroyed, 'failed' if method.receiver.id == user.id

          method.call(**options)
        end
        post '/admin/users/batch_action',
             params: {
               batch_action: 'destroy', collection_selection: [user.id, other_user.id], batch_action_inputs: inputs
             },
             as: :html
      end

      it 'still processes the other accounts' do
        expect(User.exists?(other_user.id)).to be(false)
      end

      it 'reports the accounts which could not be processed' do
        expect(flash[:alert]).to include(user.username)
      end
    end

    context 'when reactivating' do
      let(:user) { create(:user, :suspended) }
      let(:other_user) { create(:user, :suspended) }

      before do
        post '/admin/users/batch_action',
             params: { batch_action: 'reactivate', collection_selection: [user.id, other_user.id] },
             as: :html
      end

      it 'reactivates the selected users' do
        expect(User.suspended).to be_empty
      end
    end

    context 'when deleting' do
      before do
        post '/admin/users/batch_action',
             params: {
               batch_action: 'destroy', collection_selection: [user.id, other_user.id], batch_action_inputs: inputs
             },
             as: :html
      end

      it 'deletes the selected users' do
        expect(User.where(id: [user.id, other_user.id])).to be_empty
      end

      it 'sends the comment to the users by email' do
        expect(last_mail_text).to include('Comptes frauduleux')
      end
    end
  end
end
