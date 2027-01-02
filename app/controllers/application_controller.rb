# frozen_string_literal: true

require 'application_responder'

class ApplicationController < ActionController::Base
  self.responder = ApplicationResponder
  respond_to :html
  include PrivilegedFieldGuard

  # sensitive params that are only manageable by admins, on every controller
  guards_privileged_fields nil, %w[inactive two_factor_mandatory]

  # Handle CSRF token validation failures gracefully
  rescue_from ActionController::InvalidAuthenticityToken, with: :handle_invalid_token

  # stale links (e.g. a kid set inactive or a secondary assignment
  # deactivated while a page was still open) should bounce gracefully
  # instead of rendering an error page
  rescue_from CanCan::AccessDenied, with: :handle_access_denied

  # every action must perform an authorization check - a controller that
  # forgets load_and_authorize_resource fails loudly instead of being open
  check_authorization unless: :devise_controller?

  # before all others, as they check and assign the params
  before_action :drop_params_in_parts

  before_action :load_site_configuration
  before_action :logout_inactive
  before_action :authenticate_user!
  before_action :set_sentry_user
  before_action :require_two_factor_setup
  before_action :intercept_privileged_fields
  before_action :detect_empty_session

  protected

  # Rails also assigns attributes sent in parts, e.g. inactive(1i), which strong
  # params let pass but checks for the plain name (PrivilegedFieldGuard,
  # OwnCredentialsGuard) miss. Only Rails' date and time selects send them, so
  # these can't be used: use html5 date fields.
  def drop_params_in_parts(scope = params)
    case scope
    when ActionController::Parameters
      scope.delete_if { |name, _value| name.match?(/\(\d+[if]?\)\z/) }
      scope.each_value { |value| drop_params_in_parts(value) }
    when Array
      scope.each { |value| drop_params_in_parts(value) }
    end
  end

  # A failed CSRF check is logged and reported (Rails.error, i.e. Sentry):
  # some are expected (a login page left open for long, a logout in another
  # tab), others point to lost session cookies, which the context tells apart.
  # The user is sent back to the login page instead of an error page.
  def handle_invalid_token(exception)
    report_invalid_token(exception)
    reset_session
    redirect_to new_user_session_path, alert: t('flash.session_expired')
  end

  def report_invalid_token(exception)
    context = {
      authenticated: user_signed_in?,
      session_empty: session.to_hash.empty?,
      has_remember_token: remember_token?
    }
    Rails.logger.error(
      "CSRF token validation failed: #{request_log_details('User-Agent': request.user_agent, **context)}"
    )
    # sentry-rails drops InvalidAuthenticityToken by default (its
    # excluded_exceptions), the hint lets this report through
    Rails.error.report(exception, severity: :error, context: context.merge(hint: { ignore_exclusions: true }))
  end

  def handle_access_denied(exception)
    Rails.logger.warn(
      "Access denied: #{request_log_details(user: current_user&.id, subject: exception.subject.class)}"
    )
    redirect_to root_url, alert: t('flash.access_denied')
  end

  # Log warning if session is empty for authenticated user
  def detect_empty_session
    # Skip for non-authenticated actions
    return true unless user_signed_in?
    # Skip for sessions controller to avoid noise
    return true if controller_name == 'sessions'
    return unless empty_session?

    details = request_log_details(IP: request.remote_ip, 'User-Agent': request.user_agent,
                                  has_remember_token: remember_token?)
    Rails.logger.warn("Empty session detected for authenticated user: #{details}")
  end

  # nothing in the session but (at most) its id
  def empty_session?
    (session.to_hash.keys - ['session_id']).empty?
  end

  def remember_token?
    cookies[:remember_user_token].present?
  end

  # "controller=kids, action=show, key=value, ..." for the log lines above
  def request_log_details(**details)
    { controller: controller_name, action: action_name, **details }.map { |key, value| "#{key}=#{value}" }.join(', ')
  end

  # rate_limit callback - the default raises TooManyRequests, which renders an
  # empty page since there is no public/429.html
  def render_too_many_requests
    render plain: t('flash.too_many_requests'), status: :too_many_requests
  end

  def admin?
    user_signed_in? && current_user.is_a?(Admin)
  end

  # Sentry counts the affected users of an issue and tells the roles apart:
  # only the id and the role, no name or e-mail address. The scope is per
  # request (sentry-rails), the browser gets the same from the layout.
  def set_sentry_user
    return unless user_signed_in?

    Sentry.set_user(id: current_user.id)
    Sentry.set_tags(role: current_user.type)
  end

  # users who have to use two-factor authentication get no further until they
  # have set it up. Asked on every request, as a login may be weeks old
  def require_two_factor_setup
    return if devise_controller? || !user_signed_in?

    redirect_to two_factor_path if current_user.two_factor_setup_required?
  end

  def load_site_configuration
    @site = Site.load
  end

  def logout_inactive
    return true if controller_name == 'sessions'
    return true unless user_signed_in?
    return true unless current_user.inactive?

    sign_out current_user
    redirect_to root_url, alert: t('flash.user_inactive')
  end
end
