# frozen_string_literal: true

# User model
class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable and :omniauthable
  # The email must be confirmed (with a code, see ConfirmableByCode) before signing in
  devise :database_authenticatable, :confirmable, :invitable,
         :recoverable, :registerable, :rememberable, :trackable, :validatable

  include ConfirmableByCode

  # The acceptances are kept anonymized when the account is deleted (see #anonymize_user_terms)
  has_many :user_terms, dependent: :nullify
  has_many :terms, through: :user_terms
  has_many :lists, dependent: :destroy
  # Deleted in one query, as they have no destroy callbacks. Work ratings are destroyed one by one instead:
  # the global rating of their work is recalculated
  has_many :user_season_entries, dependent: :delete_all
  has_many :ratings, dependent: :delete_all
  has_many :work_ratings, dependent: :destroy
  has_many :work_progresses, dependent: :delete_all
  has_many :work_watch_dates, dependent: :delete_all
  has_many :work_watch_counts, dependent: :delete_all
  has_many :comments, dependent: :delete_all
  has_many :comment_reports, dependent: :delete_all
  has_many :notifications, dependent: :delete_all
  has_many :release_alerts, dependent: :delete_all

  has_one_attached :avatar_image

  # Sent on sign up: the terms in effect must be accepted explicitly (see RegistrationsController)
  attribute :terms_accepted, :boolean

  MAX_AVATAR_SIZE = 2.megabytes
  # Comment of an admin sent to the user when suspending or deleting their account
  ADMIN_COMMENT_MAX_LENGTH = 2000

  # Without a visit for this long, the user is told about the releases by email rather than on the site only
  INACTIVITY_DELAY = 14.days
  # The remember cookie is renewed on each visit (see ApiConcern#refresh_remember_me): the password is asked again
  # after this period anyway, so that a stolen cookie cannot be used forever
  REMEMBER_ME_MAX_PERIOD = 1.year
  # Visits are stored at most once per period, so that every request does not write the user
  LAST_SEEN_PRECISION = 1.hour

  # DiceBear "initial-face" avatars, drawn by the front app server: the mouth is the initial of the seed,
  # the username here. Must match front/shared/avatar.ts
  AVATAR_PATH = '/avatars/initial-face.svg'
  AVATAR_EYES_VARIANTS = (1..8).map { |number| format('variant%02d', number) }.freeze
  AVATAR_OPTION_KEYS = ['eyes_variant', 'background_color'].freeze

  validates :email, presence: true, uniqueness: true, format: { with: /\A[^@\s]+@([^@\s]+\.)+[^@\s]+\z/ }
  validates :username, presence: true,
                       uniqueness: true,
                       length: { minimum: 3, maximum: 30 }
  # Only when the username changes, so that an account created before these rules can still be saved
  validate :username_format, if: :will_save_change_to_username?
  validate :avatar_image_content_type
  validate :avatar_image_size
  validate :avatar_options_format
  validate :hidden_content_format
  validate :some_content_visible

  # Keeps only the work types with hidden languages, without duplicates, so that the query stays minimal
  normalizes :hidden_content, with: lambda { |hidden_content|
    hidden_content.to_h
                  .transform_keys(&:to_s)
                  .transform_values { |languages| Array.wrap(languages).map(&:to_s).uniq.sort }
                  .reject { |_work_type, languages| languages.empty? }
  }

  # Keeps the known avatar options only, as strings. Empty options mean no DiceBear avatar.
  # Anything else than an object is left as is, to be refused by the validation
  normalizes :avatar_options, with: lambda { |avatar_options|
    next avatar_options unless avatar_options.respond_to?(:each_pair)

    avatar_options.to_h.transform_keys(&:to_s).slice(*AVATAR_OPTION_KEYS).transform_values { it.to_s.downcase }.presence
  }

  scope :suspended, -> { where.not(suspended_at: nil) }
  scope :not_suspended, -> { where(suspended_at: nil) }

  before_save :keep_single_avatar
  after_create :create_default_lists
  # Before the user_terms association nullifies the user
  before_destroy :anonymize_user_terms, prepend: true

  def favorites_list
    lists.find_by(slug: List::FAVORITES_SLUG, is_auto_list: true)
  end

  # Returns the avatar URL: uploaded image first, then the DiceBear avatar, then the legacy avatar string
  def avatar_url
    return Rails.application.routes.url_helpers.rails_blob_url(avatar_image) if avatar_image.attached?
    return dicebear_avatar_url if avatar_options.present?

    avatar
  end

  # Public fields only, so that rendering a user never discloses their email by mistake:
  # the private view must be asked for explicitly (see RendersPrivateUser)
  def to_json(_arg = nil)
    UserSerializer.render(self)
  end

  # Mails are sent in the background: the request does not wait for Mailjet, and its duration
  # does not disclose whether an email was sent (e.g. resending a confirmation code)
  def send_devise_notification(notification, *)
    devise_mailer.send(notification, self, *).deliver_later
  end

  # Someone signed up with the email of this account. The visitor is not told: an unconfirmed account
  # gets a new code (its owner may be signing up again), the owner of any other account is told by email,
  # at most once an hour so that their mailbox cannot be flooded
  def handle_sign_up_attempt
    return resend_confirmation_code if !confirmed? && invitation_token.blank?
    return unless Rails.cache.write("users/#{id}/sign_up_attempt", true, expires_in: 1.hour, unless_exist: true)

    UserMailer.sign_up_attempt(self).deliver_later
  end

  def status
    return :suspended if suspended?
    return :active if confirmed?

    invitation_token.present? ? :invited : :unconfirmed
  end

  def suspended?
    suspended_at.present?
  end

  # Called on every authenticated request: Devise only tracks the sign ins, which are rare with remembered sessions
  def track_visit!
    return if last_seen_at&.after?(LAST_SEEN_PRECISION.ago)

    update_column(:last_seen_at, Time.current) # rubocop:disable Rails/SkipsModelValidations
  end

  # Users who have not visited the site recently, the last sign in standing for the visits tracked before.
  # GREATEST ignores NULL values in PostgreSQL: the latest known activity wins.
  def self.inactive_since(time)
    where('GREATEST(users.last_seen_at, users.current_sign_in_at, users.created_at) < ?', time)
  end

  # Same rule as .inactive_since, for a user already loaded
  def inactive_since?(time)
    [last_seen_at, current_sign_in_at, created_at].compact.max.before?(time)
  end

  # The user is told by email, with the comment of the admin if any. Suspending again sends nothing.
  # Without validations: an account whose profile breaks newer rules must still be suspended
  def suspend!(comment: nil)
    return if suspended?

    update_columns(suspended_at: Time.current, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
    send_account_notice(:account_suspended, comment)
  end

  # Deletes the account and all its data, then tells the user by email, with the comment of the admin if any
  def delete_account!(comment: nil)
    destroy!
    send_account_notice(:account_deleted, comment)
  end

  # Deleted by the user themselves: the email confirms it, and warns them if someone else did it
  def close_account!
    destroy!
    send_account_notice(:account_closed)
  end

  # The user is told by email that they can sign in again. Reactivating an active account sends nothing
  def reactivate!
    return unless suspended?

    update_columns(suspended_at: nil, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
    send_account_notice(:account_reactivated)
  end

  # remember_created_at is set on the first "Remember me" sign in and kept while the cookie is renewed
  def remember_me?(token, generated_at)
    super && remember_created_at.present? && remember_created_at.after?(REMEMBER_ME_MAX_PERIOD.ago)
  end

  # Devise keeps remember_created_at until the user signs out: once over the period, it is restarted
  # on the next "Remember me" sign in, otherwise the new cookie would be refused right away
  def remember_me!
    self.remember_created_at = nil if remember_created_at&.before?(REMEMBER_ME_MAX_PERIOD.ago)
    super
  end

  # Checked by Devise on sign in and on every request: a suspended user is signed out right away
  def active_for_authentication?
    super && !suspended?
  end

  # Sent as the failure reason, so that the front app can tell a suspended account from wrong credentials
  def inactive_message
    suspended? ? :suspended : super
  end

  def self.ransackable_attributes(_auth_object = nil)
    ['email', 'username', 'current_sign_in_at', 'created_at', 'suspended_at']
  end

  private

  # Unlinked from the user, and dated to the day only: the exact time of the acceptance, which is usually the
  # time of the sign up, could otherwise be matched with other records (e.g. logs) to find the user again
  def anonymize_user_terms
    day = Arel.sql("date_trunc('day', created_at)")
    user_terms.update_all(user_id: nil, created_at: day, updated_at: day) # rubocop:disable Rails/SkipsModelValidations
  end

  def send_account_notice(notice, comment = nil)
    comment = comment.to_s.strip.truncate(ADMIN_COMMENT_MAX_LENGTH).presence
    UserMailer.with(email: email, username: username, comment: comment).public_send(notice).deliver_later
  end

  def create_default_lists
    List::DEFAULT_LISTS.each do |slug, name|
      lists.create!(name: name, slug: slug, is_auto_list: true, is_public: false)
    end
  end

  def hidden_content_format
    valid = hidden_content.all? do |work_type, languages|
      Work.work_types.key?(work_type) && (languages - Work::CONTENT_LANGUAGES).empty?
    end

    errors.add(:hidden_content, 'contient un type ou une langue inconnus') unless valid
  end

  def some_content_visible
    all_hidden = Work.work_types.keys.all? do |work_type|
      (Work::CONTENT_LANGUAGES - hidden_content.fetch(work_type, [])).empty?
    end

    errors.add(:hidden_content, 'doit laisser au moins un contenu visible') if all_hidden
  end

  # DiceBear expects camelCase options
  def dicebear_avatar_url
    query = avatar_options.transform_keys { |key| key.camelize(:lower) }.merge('seed' => username)
    "#{ENV.fetch('WEB_BASE_URL', nil)}#{AVATAR_PATH}?#{query.to_query}"
  end

  # An uploaded image and a DiceBear avatar exclude each other: the last one chosen is kept
  def keep_single_avatar
    if attachment_changes['avatar_image'].is_a?(ActiveStorage::Attached::Changes::CreateOne)
      self.avatar_options = nil
    elsif avatar_options_changed? && avatar_options.present? && avatar_image.attached?
      self.avatar_image = nil
    end
  end

  def avatar_options_format
    return if avatar_options.nil?

    valid = avatar_options.is_a?(Hash) &&
            avatar_options.keys.sort == AVATAR_OPTION_KEYS.sort &&
            AVATAR_EYES_VARIANTS.include?(avatar_options['eyes_variant']) &&
            avatar_options['background_color'].match?(/\A\h{6}\z/)

    errors.add(:avatar_options, 'ne correspondent pas à un avatar disponible') unless valid
  end

  def username_format
    return if username.blank?

    # Unicode spaces included (e.g. non-breaking spaces), which String#strip leaves
    if username.match?(/\A[[:space:]]|[[:space:]]\z/)
      errors.add(:username, 'ne doit pas commencer ou finir par un espace')
    end
    # Rejects usernames made of emoji or symbols only
    errors.add(:username, 'doit contenir au moins une lettre ou un chiffre') unless username.match?(/[\p{L}\p{N}]/)
  end

  def avatar_image_content_type
    return unless avatar_image.attached?

    errors.add(:avatar_image, 'doit être une image') unless avatar_image.content_type.start_with?('image/')
  end

  def avatar_image_size
    return unless avatar_image.attached?
    return if avatar_image.byte_size <= MAX_AVATAR_SIZE

    errors.add(:avatar_image, "doit faire moins de #{MAX_AVATAR_SIZE / 1.megabyte} Mo")
  end
end
