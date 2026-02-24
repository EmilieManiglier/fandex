# frozen_string_literal: true

RSpec.configure do |config|
  config.before(:suite) do
    FileUtils.rm_rf(Capybara.save_path)
    FileUtils.mkdir_p(Capybara.save_path)
  end

  config.after(:each, type: :feature) do |example|
    if example.exception
      meta = example.metadata
      spec_filename = File.basename(meta[:example_group][:file_path]).gsub('.rb', '')
      log_path = "#{Capybara.save_path}/#{spec_filename}_#{meta[:line_number]}_rails.log"
      `tail -n 1000 #{Rails.root.join('log/test.log')} > #{log_path}`
    end
  end
end
