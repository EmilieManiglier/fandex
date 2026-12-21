# frozen_string_literal: true

class AddActivityAndNotificationSettingsToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.datetime :last_seen_at
      t.boolean :release_email_notifications, default: true, null: false
    end
  end
end
