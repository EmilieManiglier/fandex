# frozen_string_literal: true

# Normalized names of the cast and crew of a work (see WorkSearchPeople.document), found by the catalogue
# search with LIKE '%name%' through a trigram index
class AddSearchPeopleToWorks < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :search_people, :text
    add_index :works, :search_people, using: :gin, opclass: :gin_trgm_ops
  end
end
