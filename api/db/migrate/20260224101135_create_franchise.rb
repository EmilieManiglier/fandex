# frozen_string_literal: true

class CreateFranchise < ActiveRecord::Migration[8.1]
  def change
    create_table :franchises do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.text :description
      t.string :banner

      t.timestamps
    end

    add_index :franchises, :slug, unique: true
  end
end
