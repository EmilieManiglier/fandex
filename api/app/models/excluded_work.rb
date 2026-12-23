# frozen_string_literal: true

# External work that the imports skip, so that a work deleted by an admin is not imported again.
# TMDB movie and TV show ids are distinct, hence a source for each of them.
class ExcludedWork < ApplicationRecord
  enum :source, {
    tmdb_movie: 'tmdb_movie',
    tmdb_tv: 'tmdb_tv',
    anilist: 'anilist'
  }, validate: true

  validates :external_id, presence: true, uniqueness: { scope: :source }

  scope :of_work, lambda { |work|
    references = external_references(work)
    references.map { |source, external_id| where(source: source, external_id: external_id) }
              .reduce(none) { |scope, condition| scope.or(condition) }
  }

  def self.exclude!(work)
    external_references(work).each do |source, external_id|
      find_or_create_by!(source: source, external_id: external_id) { |excluded| excluded.title = work.title }
    end
  end

  # Works still in the catalog, which must not be excluded: the syncs would stop updating them
  def self.cataloged_external_ids(source, external_ids)
    return Work.where(anilist_id: external_ids).pluck(:anilist_id) if source.to_s == 'anilist'

    Work.with_tmdb_id(external_ids, source.to_s.delete_prefix('tmdb_')).pluck(:tmdb_id)
  end

  def self.external_ids(source)
    where(source: source).pluck(:external_id).to_set
  end

  def self.external_references(work)
    { "tmdb_#{work.tmdb_type}" => work.tmdb_id, 'anilist' => work.anilist_id }.compact
  end
end
