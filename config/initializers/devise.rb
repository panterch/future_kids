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
  config.password_length = 6..128
  # Idle session timeout (requires :timeoutable in User). Kept in sync with the session
  # cookie's expire_after via config.x.session_lifetime (see config/application.rb).
  config.timeout_in = Rails.application.config.x.session_lifetime
  config.reset_password_within = 6.hours
  config.sign_out_via = :delete

  # Brute-force protection: lock the account after repeated failed sign-in attempts.
  # Unlocks automatically after unlock_in; no email-based unlock.
  config.lock_strategy = :failed_attempts
  config.unlock_strategy = :time
  config.maximum_attempts = 10
  config.unlock_in = 1.hour
  config.last_attempt_warning = true

  # does not remember addresses too long for the session cookie
  require 'failure_app'
  config.warden { |manager| manager.failure_app = FailureApp }
end
