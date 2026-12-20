# frozen_string_literal: true

# The acceptances of a deleted account are kept anonymized (see User#anonymize_user_terms)
class AllowAnonymousUserTerms < ActiveRecord::Migration[8.1]
  def change
    change_column_null :user_terms, :user_id, true
  end
end
