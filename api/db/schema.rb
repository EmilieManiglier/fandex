# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2027_01_02_100000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.text "body"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum", null: false
    t.string "content_type"
    t.datetime "created_at", precision: nil, null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
  end

  create_table "comment_reports", force: :cascade do |t|
    t.bigint "comment_id", null: false
    t.bigint "user_id", null: false
    t.string "reason", null: false
    t.text "message"
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["comment_id", "user_id"], name: "index_comment_reports_on_comment_id_and_user_id", unique: true
    t.index ["comment_id"], name: "index_comment_reports_on_comment_id"
    t.index ["status"], name: "index_comment_reports_on_status"
    t.index ["user_id"], name: "index_comment_reports_on_user_id"
  end

  create_table "comments", force: :cascade do |t|
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.string "visibility", default: "private", null: false
    t.bigint "work_id", null: false
    t.boolean "spoiler", default: false, null: false
    t.datetime "moderated_at"
    t.index ["user_id"], name: "index_comments_on_user_id"
    t.index ["work_id", "user_id"], name: "index_comments_on_work_id_and_user_id"
    t.index ["work_id", "visibility"], name: "index_comments_on_work_id_and_visibility"
    t.index ["work_id"], name: "index_comments_on_work_id"
  end

  create_table "excluded_works", force: :cascade do |t|
    t.string "source", null: false
    t.integer "external_id", null: false
    t.string "title"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source", "external_id"], name: "index_excluded_works_on_source_and_external_id", unique: true
  end

  create_table "franchise_external_ids", force: :cascade do |t|
    t.bigint "franchise_id", null: false
    t.string "source", null: false
    t.integer "external_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["franchise_id"], name: "index_franchise_external_ids_on_franchise_id"
    t.index ["source", "external_id"], name: "index_franchise_external_ids_on_source_and_external_id", unique: true
  end

  create_table "franchises", force: :cascade do |t|
    t.string "banner"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.string "poster"
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.integer "works_count", default: 0, null: false
    t.index ["slug"], name: "index_franchises_on_slug", unique: true
  end

  create_table "genres", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.integer "tmdb_id"
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_genres_on_slug", unique: true
    t.index ["tmdb_id"], name: "index_genres_on_tmdb_id", unique: true
  end

  create_table "list_works", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "list_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "work_id", null: false
    t.index ["list_id", "work_id"], name: "index_list_works_on_list_id_and_work_id", unique: true
    t.index ["list_id"], name: "index_list_works_on_list_id"
    t.index ["work_id"], name: "index_list_works_on_work_id"
  end

  create_table "lists", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "description", limit: 75
    t.boolean "is_auto_list", default: false, null: false
    t.boolean "is_public", default: false, null: false
    t.integer "list_works_count", default: 0, null: false
    t.string "name", limit: 70, null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index "user_id, lower((name)::text)", name: "index_lists_on_user_id_and_lower_name", unique: true
    t.index ["user_id", "slug"], name: "index_lists_on_user_id_and_slug", unique: true
    t.index ["user_id"], name: "index_lists_on_user_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "work_id", null: false
    t.string "kind", default: "release", null: false
    t.date "released_on", null: false
    t.datetime "read_at"
    t.datetime "emailed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_notifications_on_created_at"
    t.index ["user_id", "created_at"], name: "index_notifications_on_user_id_and_created_at"
    t.index ["user_id", "work_id", "kind"], name: "index_notifications_on_user_id_and_work_id_and_kind", unique: true
    t.index ["work_id"], name: "index_notifications_on_work_id"
  end

  create_table "ratings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.float "score", default: 0.0, null: false
    t.bigint "season_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["season_id"], name: "index_ratings_on_season_id"
    t.index ["user_id", "season_id"], name: "index_ratings_on_user_id_and_season_id", unique: true
    t.index ["user_id"], name: "index_ratings_on_user_id"
  end

  create_table "release_alerts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "work_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "work_id"], name: "index_release_alerts_on_user_id_and_work_id", unique: true
    t.index ["work_id"], name: "index_release_alerts_on_work_id"
  end

  create_table "seasons", force: :cascade do |t|
    t.date "aired_at"
    t.datetime "created_at", null: false
    t.integer "episode_count"
    t.boolean "is_default", default: false, null: false
    t.integer "number", default: 1, null: false
    t.string "poster"
    t.text "synopsis"
    t.string "title"
    t.datetime "updated_at", null: false
    t.bigint "work_id", null: false
    t.index ["work_id", "number"], name: "index_seasons_on_work_id_and_number", unique: true
    t.index ["work_id"], name: "index_seasons_on_work_id"
  end

  create_table "solid_cache_entries", force: :cascade do |t|
    t.binary "key", null: false
    t.binary "value", null: false
    t.datetime "created_at", null: false
    t.bigint "key_hash", null: false
    t.integer "byte_size", null: false
    t.index ["byte_size"], name: "index_solid_cache_entries_on_byte_size"
    t.index ["key_hash", "byte_size"], name: "index_solid_cache_entries_on_key_hash_and_byte_size"
    t.index ["key_hash"], name: "index_solid_cache_entries_on_key_hash", unique: true
  end

  create_table "terms", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "effective_at", precision: nil
    t.datetime "updated_at", null: false
    t.integer "version"
    t.integer "user_terms_count", default: 0, null: false
    t.index ["version"], name: "index_terms_on_version", unique: true
  end

  create_table "user_season_entries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "list_id", null: false
    t.bigint "season_id", null: false
    t.string "status", default: "to_watch", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.datetime "watched_at"
    t.index ["list_id"], name: "index_user_season_entries_on_list_id"
    t.index ["season_id"], name: "index_user_season_entries_on_season_id"
    t.index ["user_id", "season_id", "list_id"], name: "index_user_season_entries_on_user_id_and_season_id_and_list_id", unique: true
    t.index ["user_id"], name: "index_user_season_entries_on_user_id"
  end

  create_table "user_terms", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "term_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["term_id", "user_id"], name: "index_user_terms_on_term_id_and_user_id", unique: true
    t.index ["term_id"], name: "index_user_terms_on_term_id"
    t.index ["user_id"], name: "index_user_terms_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "admin", default: false, null: false
    t.string "avatar"
    t.datetime "confirmation_sent_at", precision: nil
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at", precision: nil
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "firstname"
    t.datetime "invitation_accepted_at", precision: nil
    t.datetime "invitation_created_at", precision: nil
    t.integer "invitation_limit"
    t.datetime "invitation_sent_at", precision: nil
    t.string "invitation_token"
    t.integer "invitations_count", default: 0
    t.bigint "invited_by_id"
    t.string "invited_by_type"
    t.datetime "last_sign_in_at", precision: nil
    t.string "last_sign_in_ip"
    t.string "lastname"
    t.datetime "remember_created_at", precision: nil
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.integer "sign_in_count", default: 0, null: false
    t.string "unconfirmed_email"
    t.datetime "updated_at", null: false
    t.string "username"
    t.jsonb "hidden_content", default: {}, null: false
    t.boolean "show_real_name", default: false, null: false
    t.string "confirmation_code_digest"
    t.integer "confirmation_attempts", default: 0, null: false
    t.jsonb "avatar_options"
    t.datetime "suspended_at"
    t.datetime "last_seen_at"
    t.boolean "release_email_notifications", default: true, null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["invitation_token"], name: "index_users_on_invitation_token", unique: true
    t.index ["invited_by_id"], name: "index_users_on_invited_by_id"
    t.index ["invited_by_type", "invited_by_id"], name: "index_users_on_invited_by"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "work_duplicates", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "duplicate_work_id", null: false
    t.string "reason", default: "title_similarity", null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.bigint "work_id", null: false
    t.index ["duplicate_work_id"], name: "index_work_duplicates_on_duplicate_work_id"
    t.index ["status"], name: "index_work_duplicates_on_status"
    t.index ["work_id", "duplicate_work_id"], name: "index_work_duplicates_on_work_id_and_duplicate_work_id", unique: true
    t.index ["work_id"], name: "index_work_duplicates_on_work_id"
  end

  create_table "work_genres", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "genre_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "work_id", null: false
    t.index ["genre_id"], name: "index_work_genres_on_genre_id"
    t.index ["work_id", "genre_id"], name: "index_work_genres_on_work_id_and_genre_id", unique: true
    t.index ["work_id"], name: "index_work_genres_on_work_id"
  end

  create_table "work_progresses", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "work_id", null: false
    t.integer "current_unit", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "work_id"], name: "index_work_progresses_on_user_id_and_work_id", unique: true
    t.index ["user_id"], name: "index_work_progresses_on_user_id"
    t.index ["work_id"], name: "index_work_progresses_on_work_id"
  end

  create_table "work_ratings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.float "score", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "work_id", null: false
    t.index ["user_id", "work_id"], name: "index_work_ratings_on_user_id_and_work_id", unique: true
    t.index ["user_id"], name: "index_work_ratings_on_user_id"
    t.index ["work_id"], name: "index_work_ratings_on_work_id"
  end

  create_table "work_watch_counts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "work_id", null: false
    t.integer "count", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "work_id"], name: "index_work_watch_counts_on_user_id_and_work_id", unique: true
    t.index ["work_id"], name: "index_work_watch_counts_on_work_id"
  end

  create_table "work_watch_dates", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "work_id", null: false
    t.integer "year", null: false
    t.integer "month"
    t.integer "day"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "work_id"], name: "index_work_watch_dates_on_user_id_and_work_id", unique: true
    t.index ["work_id"], name: "index_work_watch_dates_on_work_id"
  end

  create_table "works", force: :cascade do |t|
    t.string "alternative_titles", default: [], array: true
    t.string "banner"
    t.integer "chapter_count"
    t.datetime "created_at", null: false
    t.integer "episode_count"
    t.bigint "franchise_id"
    t.float "global_rating"
    t.string "original_language"
    t.bigint "parent_work_id"
    t.string "poster"
    t.date "release_date"
    t.integer "season_number"
    t.string "slug", null: false
    t.string "source"
    t.string "status"
    t.string "title", null: false
    t.integer "tmdb_id"
    t.float "tmdb_rating"
    t.datetime "updated_at", null: false
    t.string "work_type", null: false
    t.integer "release_year"
    t.text "search_title"
    t.text "search_alternative_titles"
    t.text "search_document"
    t.text "search_slug"
    t.integer "anilist_id"
    t.float "anilist_rating"
    t.integer "runtime"
    t.datetime "runtime_synced_at"
    t.datetime "tmdb_refreshed_at"
    t.date "unit_count_updated_on"
    t.jsonb "cast_members", default: [], null: false
    t.jsonb "crew_members", default: [], null: false
    t.string "keywords", default: [], null: false, array: true
    t.datetime "credits_synced_at"
    t.text "search_people"
    t.datetime "credits_edited_at"
    t.datetime "keywords_edited_at"
    t.index ["anilist_id"], name: "index_works_on_anilist_id", unique: true
    t.index ["cast_members"], name: "index_works_on_cast_members", opclass: :jsonb_path_ops, using: :gin
    t.index ["franchise_id"], name: "index_works_on_franchise_id"
    t.index ["parent_work_id", "season_number"], name: "index_works_on_parent_work_id_and_season_number", unique: true
    t.index ["parent_work_id"], name: "index_works_on_parent_work_id"
    t.index ["release_date"], name: "index_works_on_release_date"
    t.index ["search_document"], name: "index_works_on_search_document", opclass: :gin_trgm_ops, using: :gin
    t.index ["search_people"], name: "index_works_on_search_people", opclass: :gin_trgm_ops, using: :gin
    t.index ["search_title"], name: "index_works_on_search_title_prefix", opclass: :text_pattern_ops
    t.index ["slug"], name: "index_works_on_slug", unique: true
    t.index ["tmdb_id"], name: "index_works_on_movie_tmdb_id", unique: true, where: "((work_type)::text = 'movie'::text)"
    t.index ["tmdb_id"], name: "index_works_on_tv_tmdb_id", unique: true, where: "((work_type)::text <> 'movie'::text)"
    t.index ["updated_at"], name: "index_works_on_updated_at"
    t.index ["work_type"], name: "index_works_on_work_type"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "comment_reports", "comments", on_delete: :cascade
  add_foreign_key "comment_reports", "users"
  add_foreign_key "comments", "users"
  add_foreign_key "comments", "works"
  add_foreign_key "franchise_external_ids", "franchises"
  add_foreign_key "list_works", "lists"
  add_foreign_key "list_works", "works"
  add_foreign_key "lists", "users"
  add_foreign_key "notifications", "users", on_delete: :cascade
  add_foreign_key "notifications", "works", on_delete: :cascade
  add_foreign_key "ratings", "seasons"
  add_foreign_key "ratings", "users"
  add_foreign_key "release_alerts", "users", on_delete: :cascade
  add_foreign_key "release_alerts", "works", on_delete: :cascade
  add_foreign_key "seasons", "works"
  add_foreign_key "user_season_entries", "lists"
  add_foreign_key "user_season_entries", "seasons"
  add_foreign_key "user_season_entries", "users"
  add_foreign_key "user_terms", "terms"
  add_foreign_key "user_terms", "users"
  add_foreign_key "work_duplicates", "works"
  add_foreign_key "work_duplicates", "works", column: "duplicate_work_id"
  add_foreign_key "work_genres", "genres"
  add_foreign_key "work_genres", "works"
  add_foreign_key "work_progresses", "users"
  add_foreign_key "work_progresses", "works"
  add_foreign_key "work_ratings", "users"
  add_foreign_key "work_ratings", "works"
  add_foreign_key "work_watch_counts", "users"
  add_foreign_key "work_watch_counts", "works"
  add_foreign_key "work_watch_dates", "users"
  add_foreign_key "work_watch_dates", "works"
  add_foreign_key "works", "franchises"
  add_foreign_key "works", "works", column: "parent_work_id"
end
