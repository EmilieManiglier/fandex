# frozen_string_literal: true

# Normalizes the slug like the other searchable fields: a custom slug such as "déjà-vu" must be found
# by "deja-vu" or "déjà-vu". Adds the normalized `search_slug` column (used by the relevance ranking)
# and recomputes the search columns, whose search_document contained the raw slug.
#
# Idempotent and resumable: works are "missing" until search_slug is filled (see WorkSearchColumns).
class AddSearchSlugToWorks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    add_column :works, :search_slug, :text, if_not_exists: true

    say_with_time('Recomputing works search columns') { WorkSearchColumns.refresh_all(only_missing: true) }
  end

  def down
    # search_document keeps the normalized slug: still valid for the previous code
    remove_column :works, :search_slug, if_exists: true
  end
end
