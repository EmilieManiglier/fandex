# frozen_string_literal: true

# Set by an admin to suspend an account: the user can no longer sign in until an admin reactivates it
class AddSuspendedAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :suspended_at, :datetime
  end
end
