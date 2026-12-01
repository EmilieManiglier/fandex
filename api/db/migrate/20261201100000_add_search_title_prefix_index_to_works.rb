# frozen_string_literal: true

# Supports prefix searches (LIKE 'ab%') on short terms, which the trigram index cannot serve efficiently
class AddSearchTitlePrefixIndexToWorks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  INDEX_NAME = 'index_works_on_search_title_prefix'

  def up
    add_index :works, :search_title, opclass: :text_pattern_ops, name: INDEX_NAME,
                                     algorithm: :concurrently, if_not_exists: true
  end

  def down
    remove_index :works, name: INDEX_NAME, algorithm: :concurrently, if_exists: true
  end
end
