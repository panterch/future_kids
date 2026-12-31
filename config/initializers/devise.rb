# frozen_string_literal: true

Devise.setup do |config|
  # the sender of all other mails (site settings). A proc, so it is read per
  # mail and not once at boot
  config.mailer_sender = ->(_scope) { NotificationsMailer.default_email }
  require 'devise/orm/active_record'
  config.case_insensitive_keys = [:email]
  config.strip_whitespace_keys = [:email]

  # the password reset form answers alike for known and unknown addresses (and
  # for locked accounts), so it does not tell who has an account
  config.paranoid = true
  config.skip_session_storage = [:http_auth]
  config.stretches = Rails.env.test? ? 1 : 10
  config.reconfirmable = true
  config.remember_for = 4.weeks
  config.expire_all_remember_me_on_sign_out = true
  # Rules for new passwords, existing ones that don't meet them remain valid:
  # a minimum length, and none that is known from a data leak
  # (devise-pwned_password asks haveibeenpwned.com with the first 5 characters
  # of the password's hash). If the service can't be reached, it is accepted
  config.password_length = 8..128
  config.pwned_password_check_on_sign_in = false
  config.pwned_password_open_timeout = 2
  config.pwned_password_read_timeout = 2
  # Idle session timeout (requires :timeoutable in User). Kept in sync with the session
  # cookie's expire_after via config.x.session_lifetime (see config/application.rb).
  config.timeout_in = Rails.application.config.x.session_lifetime
  config.reset_password_within = 6.hours
  # the login after a password reset asks for the second factor as usual
  config.sign_in_after_reset_password = false
  config.sign_out_via = :delete

  # Brute-force protection: lock the account after repeated failed sign-in attempts.
  # Unlocks automatically after unlock_in; no email-based unlock.
  config.lock_strategy = :failed_attempts
  config.unlock_strategy = :time
  config.maximum_attempts = 10
  config.unlock_in = 1.hour
  config.last_attempt_warning = true

  # Two-factor authentication: recovery codes of 10 characters (the length is in bytes)
  config.otp_number_of_backup_codes = 10
  config.otp_backup_code_length = 5
end
