# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ContactMessage do
  subject(:contact_message) { described_class.new(attributes) }

  let(:attributes) do
    { name: 'Jane', email: 'jane@example.com', subject: 'bug', message: 'The search does not work.' }
  end

  describe 'validations' do
    it 'is valid with all the required attributes' do
      expect(contact_message).to be_valid
    end

    it 'requires a name' do
      attributes[:name] = ''
      expect(contact_message).not_to be_valid
    end

    it 'rejects a name with a line break' do
      attributes[:name] = "Jane\r\nBcc: spam@example.com"
      expect(contact_message).not_to be_valid
    end

    it 'requires a valid email' do
      attributes[:email] = 'not-an-email'
      expect(contact_message).not_to be_valid
    end

    it 'requires a known subject' do
      attributes[:subject] = 'unknown'
      expect(contact_message).not_to be_valid
    end

    it 'requires a message of at least 10 characters' do
      attributes[:message] = 'Too short'
      expect(contact_message).not_to be_valid
    end

    it 'rejects a message longer than 5000 characters' do
      attributes[:message] = 'a' * 5001
      expect(contact_message).not_to be_valid
    end

    context 'when the subject is a media request' do
      before { attributes[:subject] = 'media_request' }

      it 'requires the title of the work' do
        expect(contact_message).not_to be_valid
      end

      it 'is valid with the title of the work' do
        attributes[:work_title] = 'Solo Leveling'
        expect(contact_message).to be_valid
      end
    end

    it 'does not require the title of the work for other subjects' do
      expect(contact_message.tap(&:validate).errors[:work_title]).to be_empty
    end
  end
end
