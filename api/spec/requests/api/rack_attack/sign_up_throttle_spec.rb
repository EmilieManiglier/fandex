# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Sign up throttling' do
  let(:path) { '/api/v1/users/sign_up' }

  def sign_up(index, headers: {})
    post path, params: {
      user: {
        email: "new_user_#{index}@fandex.fr", username: "new_user_#{index}",
        password: 'password', password_confirmation: 'password'
      }
    }, headers: headers
    # Each sign up signs the new user in: Devise refuses another sign up from a signed in user
    delete '/api/v1/users/sign_out'
  end

  before do
    create(:term)
    Rack::Attack.cache.store.flush if Rack::Attack.cache.store.respond_to?(:flush)
  end

  context 'when performing up to 10 sign ups' do
    it 'does not throttle any of the first 10 attempts' do
      10.times { |index| sign_up(index) }
      expect(response).not_to have_http_status(:too_many_requests)
    end
  end

  context 'when performing the 11th sign up' do
    before { 11.times { |index| sign_up(index) } }

    it 'throttles the 11th attempt' do
      expect(User.where(username: 'new_user_10')).not_to exist
    end
  end

  context 'when the sign ups come from different IPs' do
    it 'does not throttle them' do
      11.times { |index| sign_up(index, headers: { 'REMOTE_ADDR' => "10.0.0.#{index}" }) }
      expect(User.where(username: 'new_user_10')).to exist
    end
  end

  it 'returns an appropriate error message' do
    11.times { |index| post path, params: { user: { email: "user_#{index}@fandex.fr" } } }
    expect(response.parsed_body['error']).to include('Too many sign up attempts')
  end
end
