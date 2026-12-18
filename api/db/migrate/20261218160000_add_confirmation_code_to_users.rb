# frozen_string_literal: true

# Users confirm their email with a short code: only its digest is stored, along with the failed attempts
class AddConfirmationCodeToUsers < ActiveRecord::Migration[8.1]
  def up
    change_table :users, bulk: true do |t|
      t.string :confirmation_code_digest
      t.integer :confirmation_attempts, default: 0, null: false
    end

    # Accounts created before the email confirmation keep their access. Pending invitations stay
    # unconfirmed: accepting the invitation confirms the account
    execute <<~SQL.squish
      UPDATE users SET confirmed_at = created_at WHERE confirmed_at IS NULL AND invitation_token IS NULL
    SQL
  end

  def down
    change_table :users, bulk: true do |t|
      t.remove :confirmation_attempts, :confirmation_code_digest
    end
  end
end
