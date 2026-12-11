# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'works:refresh_search_columns' do # rubocop:disable RSpec/DescribeClass
  subject(:run_task) { Rake::Task['works:refresh_search_columns'].invoke }

  around do |example|
    original = Rake.application
    Rake.application = Rake::Application.new
    Rake::Task.define_task(:environment)
    load Rails.root.join('lib/tasks/works.rake')
    example.run
  ensure
    Rake.application = original
  end

  before do
    allow(WorkSearchColumns).to receive(:refresh_all).and_return(2)
    allow($stdout).to receive(:puts)
  end

  it 'refreshes missing search columns only by default' do
    run_task

    expect(WorkSearchColumns).to have_received(:refresh_all).with(only_missing: true)
  end

  it 'refreshes every work with ALL=1' do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('ALL').and_return('1')
    run_task

    expect(WorkSearchColumns).to have_received(:refresh_all).with(only_missing: false)
  end
end
