# frozen_string_literal: true

class DeviseInvitableAddToUsers < ActiveRecord::Migration[8.0]
  def up
    change_table :users, bulk: true do |t|
      t.string     :invitation_token
      t.datetime   :invitation_created_at
      t.datetime   :invitation_sent_at
      t.datetime   :invitation_accepted_at
      t.integer    :invitation_limit
      t.references :invited_by, polymorphic: true
      t.integer    :invitations_count, default: 0
      t.index      :invitation_token, unique: true # for invitable
      t.index      :invited_by_id
    end
  end

  def down
    change_table :users, bulk: true do |t|
      t.remove_references :invited_by, polymorphic: true
      t.remove :invitation_accepted_at,
               :invitation_created_at,
               :invitation_limit,
               :invitation_sent_at,
               :invitation_token,
               :invitations_count
    end
  end
end
