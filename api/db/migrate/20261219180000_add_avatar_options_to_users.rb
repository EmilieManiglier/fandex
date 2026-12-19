# frozen_string_literal: true

# Options of the DiceBear "initial-face" avatar chosen by the user (eyes, background color).
# The avatar URL is built from them and the username, so that the initial follows a username change.
class AddAvatarOptionsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :avatar_options, :jsonb
  end
end
