# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::ContactMessagesController do
  let(:params) do
    {
      name: 'Jane',
      email: 'jane@example.com',
      subject: 'media_request',
      work_title: 'Solo Leveling',
      message: 'Could you add this manhwa please?'
    }
  end

  before { ActionMailer::Base.deliveries.clear }

  describe '#POST /api/v1/contact_messages' do
    context 'when the visitor is not signed in' do
      before { post '/api/v1/contact_messages', params: { contact_message: params } }

      it_behaves_like 'created status'

      it_behaves_like 'json content type'

      it 'returns the sent status' do
        expect(json_response['status']).to eq('contact_message_sent')
      end

      it 'sends the message to the contact mailbox' do
        expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[ENV.fetch('CONTACT_EMAIL')]])
      end
    end

    context 'when the user is signed in' do
      include_context 'with authenticated user'

      before { post '/api/v1/contact_messages', params: { contact_message: params } }

      it_behaves_like 'created status'

      it 'mentions the account of the user in the message' do
        expect(ActionMailer::Base.deliveries.last.text_part.body.decoded).to include(user.username)
      end
    end

    context 'when the params are invalid' do
      before { post '/api/v1/contact_messages', params: { contact_message: params.merge(email: 'invalid') } }

      it_behaves_like 'unprocessable_entity status'

      it 'returns the errors' do
        expect(json_response['errors']).to eq(['Email n\'est pas valide'])
      end

      it 'does not send any email' do
        expect(ActionMailer::Base.deliveries).to be_empty
      end
    end

    context 'when a media request has no title' do
      before { post '/api/v1/contact_messages', params: { contact_message: params.merge(work_title: '') } }

      it_behaves_like 'unprocessable_entity status'

      it 'returns the error on the title' do
        expect(json_response['errors']).to eq(["Titre de l'œuvre doit être rempli(e)"])
      end
    end

    context 'when the params are missing' do
      before { post '/api/v1/contact_messages', params: { foo: 'bar' } }

      it_behaves_like 'bad_request status'
    end

    context 'when the honeypot field is filled' do
      before { post '/api/v1/contact_messages', params: { contact_message: params.merge(website: 'spam.com') } }

      it_behaves_like 'created status'

      it 'does not send any email' do
        expect(ActionMailer::Base.deliveries).to be_empty
      end
    end
  end
end
