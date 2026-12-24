# frozen_string_literal: true

# Finds the works of an actor by their TMDB person id: `cast_members @> '[{"id": 123}]'`
class AddCastMembersIndexToWorks < ActiveRecord::Migration[8.1]
  # Built without locking the writes on works
  disable_ddl_transaction!

  def change
    add_index :works, :cast_members, using: :gin, opclass: :jsonb_path_ops, algorithm: :concurrently
  end
end
