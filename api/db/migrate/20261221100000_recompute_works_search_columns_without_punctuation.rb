# frozen_string_literal: true

# SearchNormalizer now ignores punctuation and turns "&" into "and". Recomputes the search columns of every work.
class RecomputeWorksSearchColumnsWithoutPunctuation < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    say_with_time('Recomputing works search columns') { WorkSearchColumns.refresh_all(only_missing: false) }
  end

  def down
    # Columns computed by the new normalizer stay searchable by the previous code, only less tolerant
  end
end
