# frozen_string_literal: true

# Counts the acceptances of each terms version (admin) and forbids two versions with the same number
class AddUserTermsCountAndUniqueVersionToTerms < ActiveRecord::Migration[8.1]
  def up
    add_column :terms, :user_terms_count, :integer, default: 0, null: false
    execute <<~SQL.squish
      UPDATE terms SET user_terms_count = (SELECT COUNT(*) FROM user_terms WHERE user_terms.term_id = terms.id)
    SQL
    add_index :terms, :version, unique: true
  end

  def down
    remove_index :terms, :version
    remove_column :terms, :user_terms_count
  end
end
