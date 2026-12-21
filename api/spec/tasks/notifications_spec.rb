# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'notifications:releases' do # rubocop:disable RSpec/DescribeClass
  subject(:run_task) { Rake::Task['notifications:releases'].invoke }

  around do |example|
    original = Rake.application
    Rake.application = Rake::Application.new
    Rake::Task.define_task(:environment)
    load Rails.root.join('lib/tasks/notifications.rake')
    example.run
  ensure
    Rake.application = original
  end

  before do
    allow(ReleaseNotificationJob).to receive(:perform_now).and_return({ notified: 3, emailed: 1, purged: 2 })
    allow($stdout).to receive(:puts)
  end

  it 'runs the release notifications right away' do
    run_task
    expect(ReleaseNotificationJob).to have_received(:perform_now)
  end

  it 'prints the results' do
    run_task
    expect($stdout).to have_received(:puts)
      .with('3 notification(s) created, 1 email(s) sent, 2 expired notification(s) deleted')
  end
end
