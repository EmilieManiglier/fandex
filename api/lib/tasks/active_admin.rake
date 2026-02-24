# frozen_string_literal: true

# We need to build the Active Admin Tailwind stylesheets before precompiling assets
# in order for propshaft to find the active_admin.css file

namespace :active_admin do
  command = [
    'tailwindcss',
    '--input', Rails.root.join('app/assets/stylesheets/active_admin.css').to_s,
    '--output', Rails.root.join('app/assets/builds/active_admin.css').to_s,
    '--minify' # minify
  ]
  desc 'Build Active Admin Tailwind stylesheets'
  task build: :environment do
    # Create the builds directory if it doesn't exist
    FileUtils.mkdir_p(Rails.root.join('app/assets/builds'))

    system(*command, exception: true)
  end

  desc 'Watch Active Admin Tailwind stylesheets'
  task watch: :environment do
    command.push('--watch')
    system(*command)
  end
end

['assets:precompile', 'test:prepare', 'spec:prepare', 'db:test:prepare'].each do |task|
  next unless Rake::Task.task_defined?(task)

  Rake::Task[task].enhance(['active_admin:build'])
end
