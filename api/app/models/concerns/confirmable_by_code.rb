# frozen_string_literal: true

# Replaces the Devise confirmation link with a short numeric code, sent by email and typed on the front app.
# The same code confirms the email on sign up, and the new email of a signed in user (Devise reconfirmable:
# the new email waits in unconfirmed_email until it is confirmed).
# Only the digest of the code is stored, and it is short lived with a limited number of attempts,
# as a 6 digit code could otherwise be guessed
module ConfirmableByCode
  extend ActiveSupport::Concern

  CONFIRMATION_CODE_LENGTH = 6
  CONFIRMATION_CODE_VALIDITY = 30.minutes
  # Wrong codes allowed in a window, whatever the number of codes sent: a new code does not reset them,
  # otherwise asking for a code every minute would allow unlimited guesses
  CONFIRMATION_CODE_MAX_ATTEMPTS = 10
  CONFIRMATION_CODE_ATTEMPTS_WINDOW = 1.hour
  # Minimum delay between two codes, so that the mailbox cannot be flooded
  CONFIRMATION_CODE_RESEND_DELAY = 1.minute

  included do
    # The code typed by the user, never stored: the errors are added to it
    attr_accessor :confirmation_code
  end

  # Confirms the email when the code is right. Returns false and fills the errors otherwise
  def confirm_by_code(code)
    self.confirmation_code = code

    with_lock do
      error = confirmation_code_error(code)
      next confirm_and_clear_code if error.nil?

      count_failed_attempt if error == :invalid
      errors.add(error == :already_confirmed ? :email : :confirmation_code, error)
      false
    end
  end

  # Sends a new code, which invalidates the previous one
  def resend_confirmation_code
    return if !pending_any_confirmation? || confirmation_code_recently_sent?

    @raw_confirmation_token = nil
    resend_confirmation_instructions
  end

  # Keeps the current email: the code sent to the new one can no longer be used
  def cancel_email_change
    self.unconfirmed_email = nil
    self.confirmation_code_digest = nil
    save(validate: false)
  end

  def pending_any_confirmation?
    !confirmed? || pending_reconfirmation?
  end

  protected

  # Called by Devise on sign up and on resend: the raw code is the "token" sent by DeviseMailer
  def generate_confirmation_token
    @raw_confirmation_token = SecureRandom.random_number(10**CONFIRMATION_CODE_LENGTH)
                                          .to_s
                                          .rjust(CONFIRMATION_CODE_LENGTH, '0')
    self.confirmation_code_digest = digest_confirmation_code(@raw_confirmation_token)
    self.confirmation_attempts = 0 unless confirmation_attempts_window_open?
    self.confirmation_sent_at = Time.now.utc
  end

  private

  def confirmation_code_error(code)
    return :already_confirmed unless pending_any_confirmation?
    return :too_many_attempts if confirmation_attempts >= CONFIRMATION_CODE_MAX_ATTEMPTS
    return :expired if confirmation_code_expired?

    :invalid unless valid_confirmation_code?(code)
  end

  # Without validation, like Devise when it stores its tokens
  def count_failed_attempt
    self.confirmation_attempts += 1
    save(validate: false)
  end

  def confirm_and_clear_code
    self.confirmation_code_digest = nil
    self.confirmation_attempts = 0
    confirm
  end

  # The failed attempts are kept while codes keep being sent within the window
  def confirmation_attempts_window_open?
    confirmation_sent_at.present? && confirmation_sent_at > CONFIRMATION_CODE_ATTEMPTS_WINDOW.ago
  end

  def valid_confirmation_code?(code)
    return false if code.blank? || confirmation_code_digest.blank?

    ActiveSupport::SecurityUtils.secure_compare(confirmation_code_digest, digest_confirmation_code(code.to_s.strip))
  end

  def confirmation_code_expired?
    confirmation_sent_at.nil? || confirmation_sent_at < CONFIRMATION_CODE_VALIDITY.ago
  end

  def confirmation_code_recently_sent?
    confirmation_sent_at.present? && confirmation_sent_at > CONFIRMATION_CODE_RESEND_DELAY.ago
  end

  def digest_confirmation_code(code)
    Devise.token_generator.digest(self.class, :confirmation_code_digest, code)
  end
end
