# frozen_string_literal: true

# Two-factor authentication by an authenticator app (TOTP), with one-time
# recovery codes for a lost phone. Columns of the user:
#
# - otp_required_for_login: it is active, a login asks for a code
# - otp_secret (encrypted), consumed_timestep: the secret shared with the app,
#   and the last code used, as each code is only valid once
# - otp_backup_codes: digests of the unused recovery codes
# - two_factor_mandatory: the user has to set it up and can't turn it off.
#   The default for new users, editable by admins
module TwoFactor
  extend ActiveSupport::Concern

  # only the methods of the recovery codes: as a devise module it would also
  # add a login strategy, which counts a wrong password twice (:lockable).
  # Users::OtpController takes the recovery codes instead
  include Devise::Models::TwoFactorBackupable

  # to be set up before the user can do anything else
  def two_factor_setup_required?
    two_factor_mandatory? && !otp_required_for_login?
  end

  # tells whether the secret has changed, nil without one
  def otp_secret_digest
    Digest::SHA256.hexdigest(otp_secret) if otp_secret
  end

  # Activates it with the secret the user has scanned, if +code+ proves that
  # their app has it. Returns the recovery codes, or nil for a wrong code.
  def enable_two_factor(secret, code)
    self.otp_secret = secret
    self.consumed_timestep = nil # belongs to the previous secret
    unless validate_and_consume_otp!(code)
      restore_attributes(%w[otp_secret consumed_timestep])
      return
    end

    self.otp_required_for_login = true
    # "remember me" cookies from before were given out without a code
    forget_me!
    renew_recovery_codes
  end

  # Replaces the recovery codes and returns the new ones - they are readable
  # only now, the database has their digests.
  def renew_recovery_codes
    codes = generate_otp_backup_codes!
    save!(validate: false)
    codes
  end

  def disable_two_factor
    self.otp_required_for_login = false
    self.otp_secret = nil
    self.consumed_timestep = nil
    self.otp_backup_codes = []
    save!(validate: false)
  end

  # By an admin, for a user who lost their phone and recovery codes: it has to
  # be set up again at the next login.
  def reset_two_factor
    self.two_factor_mandatory = true
    disable_two_factor
    forget_me!
  end

  # Checks a code of the app or a recovery code, and uses it up. Locked, so that
  # simultaneous requests can't use the same code.
  def consume_second_factor(code)
    code = code.to_s.gsub(/\s/, '').downcase
    return false if code.blank?

    with_lock { validate_and_consume_otp!(code) || invalidate_otp_backup_code!(code) }
  end
end
