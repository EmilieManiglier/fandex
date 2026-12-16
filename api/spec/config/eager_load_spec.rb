# frozen_string_literal: true

require 'rails_helper'

# Production eager loads every class at boot, so any class-level error
# (e.g. skipping an undefined callback) would prevent the app from starting
RSpec.describe 'Eager loading' do
  it 'loads the whole application without error' do
    expect { Rails.application.eager_load! }.not_to raise_error
  end
end
