# frozen_string_literal: true

# Lets PublicCache read the catalogue version (latest work update) without scanning the works. Built concurrently:
# an import may be writing works meanwhile.
class AddUpdatedAtIndexToWorks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :works, :updated_at, algorithm: :concurrently
  end
end
