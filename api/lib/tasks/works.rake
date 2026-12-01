# frozen_string_literal: true

namespace :works do
  desc 'Recompute works search columns. Missing ones only by default (run after deploys), all of them with ALL=1 ' \
       '(required after a change of SearchNormalizer or WorkSearchColumns.compute)'
  task refresh_search_columns: :environment do
    only_missing = ENV['ALL'].blank?
    updated = WorkSearchColumns.refresh_all(only_missing: only_missing)

    puts "#{updated} work(s) updated#{' (missing search columns only)' if only_missing}"
  end
end
