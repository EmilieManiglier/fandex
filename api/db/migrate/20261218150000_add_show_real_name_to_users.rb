# frozen_string_literal: true

# Whether the user publishes their firstname and lastname to the other users (private by default)
class AddShowRealNameToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :show_real_name, :boolean, default: false, null: false
  end
end
