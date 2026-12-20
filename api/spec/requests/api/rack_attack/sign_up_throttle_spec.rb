# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Sign up throttling' do
  let(:path) { '/api/v1/users/sign_up' }

  # Returns the status of the sign up itself: the sign out made afterwards replaces `response`
  def sign_up(index, headers: {}, format: nil)
    post format ? "#{path}.#{format}" : path, params: {
      user: {
        email: "new_user_#{index}@fandex.fr", username: "new_user_#{index}",
        password: 'password', password_confirmation: 'password', terms_accepted: true
      }
    }, headers: headers
    status = response.status
    # Each sign up signs the new user in: Devise refuses another sign up from a signed in user
    delete '/api/v1/users/sign_out'
    status
  end

  before do
    create(:term)
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  context 'when performing up to 10 sign ups' do
    it 'creates every account' do
      statuses = Array.new(10) { |index| sign_up(index) }
      expect(statuses).to all(eq(201))
    end
  end

  context 'when performing the 11th sign up' do
    it 'throttles the 11th attempt' do
      10.times { |index| sign_up(index) }
      expect(sign_up(10)).to eq(429)
    end
  end

  context 'when the 11th sign up uses a format suffix' do
    it 'counts it with the other sign ups and throttles it' do
      10.times { |index| sign_up(index) }
      expect(sign_up(10, format: 'json')).to eq(429)
    end
  end

  context 'when every sign up uses a format suffix' do
    it 'throttles the 11th attempt' do
      10.times { |index| sign_up(index, format: 'json') }
      expect(sign_up(10, format: 'json')).to eq(429)
    end
  end

  context 'when the sign ups come from different IPs' do
    it 'does not throttle them' do
      10.times { |index| sign_up(index, headers: { 'REMOTE_ADDR' => "10.0.0.#{index}" }) }
      expect(sign_up(10, headers: { 'REMOTE_ADDR' => '10.0.0.10' })).to eq(201)
    end
  end

  it 'returns an appropriate error message' do
    11.times { |index| post path, params: { user: { email: "user_#{index}@fandex.fr" } } }
    expect(response.parsed_body['error']).to include('Too many sign up attempts')
  end
end
