# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/contact_messages', type: :request do
  path '/api/v1/contact_messages' do
    post('send a message to the contact mailbox') do
      tags 'Contact'
      description 'Open to visitors and signed in users, limited to 5 messages per hour per IP address'
      consumes 'application/json'
      parameter name: :contact_message, in: :body, schema: {
        type: :object,
        properties: {
          contact_message: {
            type: :object,
            properties: {
              name: { type: :string },
              email: { type: :string },
              subject: { type: :string, enum: ContactMessage::SUBJECTS },
              work_title: { type: :string, description: 'Required when the subject is media_request' },
              message: { type: :string }
            },
            required: ['name', 'email', 'subject', 'message']
          }
        }
      }

      response(201, 'successful') do
        let(:contact_message) do
          {
            contact_message: {
              name: 'Jane',
              email: 'jane@example.com',
              subject: 'media_request',
              work_title: 'Solo Leveling',
              message: 'Could you add this manhwa please?'
            }
          }
        end

        schema type: :object, properties: { status: { type: :string } }
        after do |example|
          example.metadata[:response][:content] = {
            'application/json' => {
              example: JSON.parse(response.body, symbolize_names: true)
            }
          }
        end

        run_test!
      end

      response(422, 'unprocessable entity') do
        let(:contact_message) do
          { contact_message: { name: '', email: 'invalid', subject: 'other', message: 'Hello' } }
        end

        schema type: :object, properties: { errors: { type: :array, items: { type: :string } } }

        run_test!
      end
    end
  end
end
