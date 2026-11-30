# frozen_string_literal: true

# Enables accent-insensitive search on works (e.g. "pokemon" matches "Pokémon")
class EnableUnaccentExtension < ActiveRecord::Migration[8.1]
  def change
    enable_extension 'unaccent'
  end
end
