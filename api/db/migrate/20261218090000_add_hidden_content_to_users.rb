# frozen_string_literal: true

# Content the user does not want to see in the catalogue: hidden language groups by work type
class AddHiddenContentToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :hidden_content, :jsonb, default: {}, null: false
  end
end
