# frozen_string_literal: true

# In-memory cache of the responses that depend on the catalogue only: the ones of the signed out visitors (and
# robots). Kept out of Rails.cache, stored in the database, whose reads would cost as much database transfer as the
# queries they save. Bounded in size for the small server instance, emptied on restart. Each Puma process holds its
# own cache: with workers (WEB_CONCURRENCY), the memory used grows by MAX_SIZE per worker.
module PublicCache
  EXPIRES_IN = 1.hour
  MAX_SIZE = 32.megabytes
  # A cached response is served without any database query while the catalogue version is kept
  VERSION_EXPIRES_IN = 30.seconds

  def self.store
    Rails.configuration.x.public_cache_store
  end

  # Changes whenever a work is saved or deleted, by the server or by an import running elsewhere: the entries of
  # the previous version are never read again, VERSION_EXPIRES_IN at most after the change. The changes that do not
  # touch the work timestamps show up once the entry expires: the genres of a work, the runtimes and credits filled
  # by TmdbRuntimeSyncJob and TmdbCreditsSyncJob, the works moved by a franchise merge.
  def self.catalogue_version
    store.fetch('catalogue_version', expires_in: VERSION_EXPIRES_IN) do
      Work.pick(Arel.sql('COUNT(*)'), Arel.sql('EXTRACT(EPOCH FROM MAX(updated_at))')).join('-')
    end
  end

  # Cached JSON string of the block result, nil (not cached) when the block returns nil
  def self.fetch(*key)
    store.fetch([*key, catalogue_version], expires_in: EXPIRES_IN, skip_nil: true) do
      result = yield
      result.is_a?(String) || result.nil? ? result : result.to_json
    end
  end
end
