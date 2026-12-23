# frozen_string_literal: true

# External works an admin deleted and that the imports must not bring back (e.g. pornographic works missed
# by the TMDB filters)
class CreateExcludedWorks < ActiveRecord::Migration[8.1]
  def change
    create_table :excluded_works do |t|
      t.string :source, null: false
      t.integer :external_id, null: false
      t.string :title

      t.timestamps
    end
    add_index :excluded_works, [:source, :external_id], unique: true
  end
end
