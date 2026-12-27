# frozen_string_literal: true

# Personal data of a user, exported on their request (GDPR rights of access and to data portability).
# Each column of the exported tables is either exported, under a key meant for the user rather than its column
# name, or excluded on purpose: the spec fails on a new column left unclassified, so that no personal data is
# forgotten. The works and seasons are referenced by their title and slug, without any internal identifier.
class UserDataExport < ApplicationService
  EXPORTED_COLUMNS = {
    User => {
      'email' => :email,
      'unconfirmed_email' => :pending_email,
      'username' => :username,
      'firstname' => :firstname,
      'lastname' => :lastname,
      'show_real_name' => :real_name_shown_publicly,
      'avatar_options' => :generated_avatar,
      'hidden_content' => :hidden_languages_by_work_type,
      'created_at' => :signed_up_at,
      'confirmed_at' => :email_confirmed_at,
      'invitation_accepted_at' => :invitation_accepted_at,
      'sign_in_count' => :sign_in_count,
      'current_sign_in_at' => :latest_sign_in_at,
      'current_sign_in_ip' => :latest_sign_in_ip,
      'last_sign_in_at' => :previous_sign_in_at,
      'last_sign_in_ip' => :previous_sign_in_ip,
      'last_seen_at' => :latest_visit_at,
      'release_email_notifications' => :release_emails_enabled
    },
    UserTerm => { 'created_at' => :accepted_at },
    List => {
      'name' => :name,
      'slug' => :slug,
      'description' => :description,
      'is_public' => :public,
      'is_auto_list' => :default_list,
      'created_at' => :created_at
    },
    ListWork => { 'created_at' => :added_at },
    UserSeasonEntry => { 'status' => :status, 'watched_at' => :watched_at, 'created_at' => :added_at },
    WorkRating => { 'score' => :score, 'updated_at' => :rated_at },
    Rating => { 'score' => :score, 'updated_at' => :rated_at },
    WorkProgress => { 'current_unit' => :episodes_or_chapters_reached, 'updated_at' => :updated_at },
    WorkWatchDate => { 'year' => :year, 'month' => :month, 'day' => :day },
    WorkWatchCount => { 'count' => :times_watched },
    Comment => { 'content' => :content, 'visibility' => :visibility, 'spoiler' => :spoiler,
                 'moderated_at' => :moderated_at, 'created_at' => :created_at, 'updated_at' => :updated_at },
    CommentReport => { 'reason' => :reason, 'message' => :message, 'status' => :status, 'created_at' => :reported_at },
    Notification => { 'released_on' => :released_on, 'read_at' => :read_at, 'emailed_at' => :emailed_at,
                      'created_at' => :notified_at },
    ReleaseAlert => { 'created_at' => :asked_at }
  }.freeze

  # Identifiers (replaced by the references to the works), counters and technical dates are left out everywhere
  EXCLUDED_COLUMNS = {
    User => [
      'id', 'updated_at', 'admin', 'suspended_at',
      # Secrets and their technical data
      'encrypted_password', 'reset_password_token', 'reset_password_sent_at', 'remember_created_at',
      'confirmation_token', 'confirmation_sent_at', 'confirmation_code_digest', 'confirmation_attempts',
      'invitation_token', 'invitation_created_at', 'invitation_sent_at', 'invitation_limit', 'invitations_count',
      'invited_by_id', 'invited_by_type',
      # Exported as the avatar URL
      'avatar'
    ],
    UserTerm => ['id', 'user_id', 'term_id', 'updated_at'],
    List => ['id', 'user_id', 'list_works_count', 'updated_at'],
    ListWork => ['id', 'list_id', 'work_id', 'updated_at'],
    UserSeasonEntry => ['id', 'user_id', 'list_id', 'season_id', 'updated_at'],
    WorkRating => ['id', 'user_id', 'work_id', 'created_at'],
    Rating => ['id', 'user_id', 'season_id', 'created_at'],
    WorkProgress => ['id', 'user_id', 'work_id', 'created_at'],
    WorkWatchDate => ['id', 'user_id', 'work_id', 'created_at', 'updated_at'],
    WorkWatchCount => ['id', 'user_id', 'work_id', 'created_at', 'updated_at'],
    Comment => ['id', 'user_id', 'work_id'],
    # The reported comment belongs to another user: only its work is exported
    CommentReport => ['id', 'user_id', 'comment_id', 'updated_at'],
    # A single kind of notification so far: the release of a work
    Notification => ['id', 'user_id', 'work_id', 'kind', 'updated_at'],
    ReleaseAlert => ['id', 'user_id', 'work_id', 'updated_at']
  }.freeze

  def initialize(user:)
    super()
    @user = user
  end

  def call
    {
      exported_at: Time.current,
      account: exported(user).merge(avatar_url: user.avatar_url),
      terms_acceptances: user.user_terms.includes(:term).order(:created_at).map do |user_term|
        exported(user_term).merge(version: user_term.term.version)
      end,
      lists: lists,
      work_ratings: with_work(user.work_ratings),
      season_ratings: user.ratings.includes(season: :work).map do |rating|
        exported(rating).merge(season: season_reference(rating.season))
      end,
      progresses: with_work(user.work_progresses),
      watch_dates: with_work(user.work_watch_dates),
      watch_counts: with_work(user.work_watch_counts),
      comments: with_work(user.comments.order(:created_at)),
      comment_reports: comment_reports,
      **releases
    }.as_json
  end

  private

  def releases
    {
      release_notifications: with_work(user.notifications.order(:created_at)),
      release_alerts: with_work(user.release_alerts.order(:created_at))
    }
  end

  attr_reader :user

  def lists
    user.lists.default_first.includes(list_works: :work, user_season_entries: { season: :work }).map do |list|
      exported(list).merge(
        works: list.list_works.map { exported(it).merge(work: work_reference(it.work)) },
        seasons: list.user_season_entries.map { exported(it).merge(season: season_reference(it.season)) }
      )
    end
  end

  def comment_reports
    user.comment_reports.includes(comment: :work).order(:created_at).map do |report|
      exported(report).merge(work: work_reference(report.comment.work))
    end
  end

  def with_work(records)
    records.includes(:work).map { exported(it).merge(work: work_reference(it.work)) }
  end

  def exported(record)
    EXPORTED_COLUMNS.fetch(record.class).to_h { |column, key| [key, record[column]] }
  end

  def work_reference(work)
    { title: work.title, work_type: work.work_type, slug: work.slug, season_number: work.season_number }.compact
  end

  def season_reference(season)
    { work: work_reference(season.work), number: season.number, title: season.title }.compact
  end
end
