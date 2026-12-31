# frozen_string_literal: true

module Users
  class SessionsController < Devise::SessionsController
    # Prevent caching of the login page to avoid stale CSRF tokens
    before_action :set_no_cache, only: [:new]

    # Throttle repeated sign-in attempts from a single IP, regardless of which
    # account is targeted (covers credential stuffing / password spraying).
    rate_limit to: 20, within: 5.minutes, only: :create, name: 'ip',
               with: :render_too_many_requests

    # Throttle repeated sign-in attempts against a single account, regardless of
    # source IP (covers distributed brute-force). Complements Devise's :lockable,
    # which only kicks in after config.maximum_attempts. Requests without an
    # email fall back to the IP so they don't all share one bucket.
    rate_limit to: 10, within: 5.minutes, only: :create, name: 'email',
               by: -> { params.dig(:user, :email).to_s.strip.downcase.presence || request.remote_ip },
               with: :render_too_many_requests

    # Devise would let any current_user of the before_actions check the
    # submitted password, so before the throttling above. Only create does.
    skip_before_action :allow_params_authentication!, only: :create

    # With two-factor authentication a correct password doesn't sign in yet,
    # it leads to the code (Users::OtpController).
    def create
      user = User.find_for_database_authentication(email: sign_in_params[:email].to_s)
      if user&.otp_required_for_login?
        check_password(user)
        remember_pending_login(user)
        redirect_to user_otp_path
      else
        allow_params_authentication!
        super
      end
    end

    private

    # a wrong password or a locked account answers as Devise does for a user
    # without two-factor authentication, and counts for the lock (:lockable)
    def check_password(user)
      return if user.valid_for_authentication? { user.valid_password?(sign_in_params[:password].to_s) }

      throw :warden, auth_options.merge(message: :invalid)
    end

    def remember_pending_login(user)
      session[OtpController::SESSION_KEY] = {
        'user_id' => user.id,
        'password_salt' => user.authenticatable_salt,
        'remember_me' => Devise::TRUE_VALUES.include?(sign_in_params[:remember_me]),
        'expires_at' => OtpController::VALID_FOR.from_now.to_i
      }
    end

    def set_no_cache
      response.headers['Cache-Control'] = 'no-cache, no-store, max-age=0, must-revalidate'
      response.headers['Pragma'] = 'no-cache'
      response.headers['Expires'] = 'Fri, 01 Jan 1990 00:00:00 GMT'
    end
  end
end
