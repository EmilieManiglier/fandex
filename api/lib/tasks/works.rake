# frozen_string_literal: true

namespace :works do
   desc 'Recompute works search columns. Missing ones only by default; use ALL=1 after old writers stop on deploy, ' \
        'or after changes to SearchNormalizer or WorkSearchColumns.compute'
  task refresh_search_columns: :environment do
    only_missing = ENV['ALL'].blank?
    updated = WorkSearchColumns.refresh_all(only_missing: only_missing)

    puts "#{updated} work(s) updated#{' (missing search columns only)' if only_missing}"
  end
end
