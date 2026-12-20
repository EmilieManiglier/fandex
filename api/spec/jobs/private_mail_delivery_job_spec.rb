# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PrivateMailDeliveryJob do
  it 'does not log its arguments' do
    expect(described_class.log_arguments?).to be(false)
  end
end
