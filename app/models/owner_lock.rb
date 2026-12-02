# The owner's own password. The money pages (earnings, wallet, payroll, salary, payment setup, margins) open only after it is typed,
# and lock again after 15 minutes without use. It is not the admin's login password.
class OwnerLock < ApplicationRecord
  IDLE_MINUTES = 15
  MAX_FAILED = 5
  LOCK_MINUTES = 15

  has_secure_password
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true

  def self.current = first
  def self.set? = exists?

  # forgotten password: run in the server console  bin/rails runner 'OwnerLock.reset!'  and set a new one
  def self.reset! = delete_all

  RESET_HOURS = 1

  def locked? = locked_until.present? && locked_until.future?

  # ----- forgotten password: a link goes to the owner's e-mail address -----
  def reset_email = owner_email.presence || AdminUser.order(:id).first&.email

  def masked_email
    local, domain = reset_email.to_s.split("@", 2)
    return "" if local.blank? || domain.blank?
    "#{local[0]}#{'•' * [local.length - 1, 2].max}@#{domain}"
  end

  def reset_recently_sent? = reset_sent_at.present? && reset_sent_at > 2.minutes.ago

  # a new single-use token (only its fingerprint is kept)
  def start_reset!
    token = SecureRandom.urlsafe_base64(32)
    update_columns(reset_digest: Digest::SHA256.hexdigest(token), reset_sent_at: Time.current)
    token
  end

  def reset_token_ok?(token)
    reset_digest.present? && reset_sent_at.present? && reset_sent_at > RESET_HOURS.hours.ago &&
      ActiveSupport::SecurityUtils.secure_compare(reset_digest, Digest::SHA256.hexdigest(token.to_s))
  end

  def finish_reset!(password, confirmation)
    self.password = password
    self.password_confirmation = confirmation
    return false unless save
    update_columns(reset_digest: nil, reset_sent_at: nil, failed_attempts: 0, locked_until: nil)
    true
  end

  def register_failure!
    attempts = failed_attempts + 1
    if attempts >= MAX_FAILED
      update_columns(failed_attempts: 0, locked_until: LOCK_MINUTES.minutes.from_now)
    else
      update_columns(failed_attempts: attempts)
    end
  end

  def clear_failures! = update_columns(failed_attempts: 0, locked_until: nil)
end
