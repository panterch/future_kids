# frozen_string_literal: true

# The signed-in user's own two-factor authentication: turning it on and off,
# moving to another phone, new recovery codes. Once it is active, each change
# asks for a code, so that a login left open is not enough.
class TwoFactorsController < ApplicationController
  SESSION_KEY = :two_factor_setup

  skip_before_action :require_two_factor_setup
  authorize_resource class: false

  # Throttle guessing of the codes
  rate_limit to: 10, within: 5.minutes, except: %i[show new], by: -> { current_user.id },
             with: :render_too_many_requests

  before_action :require_code, only: %i[start recovery_codes destroy]
  before_action :load_secret, only: :new
  # the secret and the recovery codes must not stay in the browser's cache
  before_action :no_store, only: %i[new create recovery_codes]

  def show; end

  # the secret stays in the (encrypted) session until a code of the app has
  # proven that it was scanned; until then a previous one remains valid
  def start
    session[SESSION_KEY] = { 'secret' => User.generate_otp_secret, 'replaces' => current_user.otp_secret_digest }
    redirect_to new_two_factor_path
  end

  def new; end

  def create
    @recovery_codes = enable_two_factor
    return if performed?

    if @recovery_codes
      # later: a mail server that fails must not keep the user from seeing
      # the recovery codes
      NotificationsMailer.two_factor_enabled(current_user).deliver_later
      render :recovery_codes
    else
      flash.now[:alert] = t('two_factors.flash.wrong_code')
      render :new, status: :unprocessable_content
    end
  end

  def recovery_codes
    @recovery_codes = current_user.renew_recovery_codes
  end

  def destroy
    current_user.disable_two_factor
    redirect_to two_factor_path, notice: t('two_factors.flash.disabled')
  end

  private

  def require_code
    return unless current_user.otp_required_for_login?
    return if current_user.consume_second_factor(params[:otp_attempt])

    redirect_to two_factor_path, alert: t('two_factors.flash.wrong_code')
  end

  # locked, so that no other session changes it after the check of load_secret
  def enable_two_factor
    current_user.with_lock do
      load_secret
      codes = current_user.enable_two_factor(@secret, params[:otp_attempt].to_s) if @secret
      session.delete(SESSION_KEY) if codes
      codes
    end
  end

  # The secret of the setup that was started - unless the two-factor
  # authentication has changed since: start asked for a code of the previous
  # one, or for none if it wasn't active yet.
  def load_secret
    setup = session[SESSION_KEY]
    @secret = setup['secret'] if setup && setup['replaces'] == current_user.otp_secret_digest
    return if @secret

    session.delete(SESSION_KEY)
    redirect_to two_factor_path
  end
end
