# frozen_string_literal: true

# TMDB numbers movies and TV shows separately: a movie and a TV show (series or anime) can share the same id
class ScopeWorksTmdbIdByTmdbType < ActiveRecord::Migration[8.1]
  def change
    remove_index :works, :tmdb_id, unique: true, name: 'index_works_on_tmdb_id'
    add_index :works, :tmdb_id, unique: true, where: "work_type = 'movie'", name: 'index_works_on_movie_tmdb_id'
    add_index :works, :tmdb_id, unique: true, where: "work_type <> 'movie'", name: 'index_works_on_tv_tmdb_id'
  end
end
