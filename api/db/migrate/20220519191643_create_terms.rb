# frozen_string_literal: true

class CreateTerms < ActiveRecord::Migration[8.0]
  def change
    create_table :terms do |t|
      t.timestamp :effective_at
      t.integer :version
      t.timestamps
    end

    create_table :user_terms do |t|
      t.belongs_to :user, null: false, foreign_key: true
      t.belongs_to :term, null: false, foreign_key: true
      t.timestamps
    end

    add_index :user_terms, [:term_id, :user_id], unique: true
  end
end
