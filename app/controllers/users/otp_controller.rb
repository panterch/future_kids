# frozen_string_literal: true

module Users
  # The second step of a login with two-factor authentication: the code of the
  # authenticator app, or a recovery code. Users::SessionsController has
  # checked the password and left the pending login in the session; the user is
  # not signed in before the code is right.
  class OtpController < DeviseController
    SESSION_KEY = :pending_login
    VALID_FOR = 10.minutes

    prepend_before_action :require_no_authentication

    # Throttle guessing. :lockable counts wrong codes as well (see create)
    rate_limit to: 20, within: 5.minutes, only: :create, with: :render_too_many_requests

    before_action :load_pending_user

    def new; end

    def create
      if @user.valid_for_authentication? { @user.consume_second_factor(params[:otp_attempt]) }
        complete_login
      elsif @user.access_locked?
        session.delete(SESSION_KEY)
        redirect_to new_user_session_path, alert: t('two_factors.flash.locked')
      else
        flash.now[:alert] = t('two_factors.flash.wrong_code')
        render :new, status: :unprocessable_content
      end
    end

    private

    # a new password ends pending logins, as it ends all sessions of the user
    def load_pending_user
      pending = session[SESSION_KEY]
      @user = User.find_by(id: pending['user_id']) if pending && pending['expires_at'] > Time.current.to_i
      return if @user && @user.authenticatable_salt == pending['password_salt']

      session.delete(SESSION_KEY)
      redirect_to new_user_session_path, alert: t('flash.session_expired')
    end

    def complete_login
      @user.remember_me = session.delete(SESSION_KEY)['remember_me']
      sign_in(:user, @user)
      redirect_to after_sign_in_path_for(@user), notice: t('devise.sessions.signed_in')
    end
  end
end
