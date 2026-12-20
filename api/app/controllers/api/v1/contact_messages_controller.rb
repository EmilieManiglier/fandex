# frozen_string_literal: true

module Api
  module V1
    # Contact form of the front app: open to visitors and signed in users (see rack_attack.rb for the rate limit)
    class ContactMessagesController < ApiController
      def create
        # Honeypot: the field is hidden to humans, bots filling it get a success without any mail sent
        return render_sent if params.dig(:contact_message, :website).present?

        contact_message = ContactMessage.new(contact_message_params)

        if contact_message.valid?
          ContactMailer.with(contact: contact_message.attributes, user: current_user).new_message.deliver_later
          render_sent
        else
          render json: { errors: contact_message.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def contact_message_params
        params.expect(contact_message: [:name, :email, :subject, :work_title, :message])
      end

      def render_sent
        render json: { status: 'contact_message_sent' }, status: :created
      end
    end
  end
end
