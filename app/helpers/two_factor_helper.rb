# frozen_string_literal: true

module TwoFactorHelper
  # whether two-factor authentication is active for +user+, for admins. One's
  # own badge leads to the settings
  def two_factor_badge(user)
    badge = if user.otp_required_for_login?
              tag.span(icon_text('shield-check', '2FA'), class: 'badge text-bg-success',
                                                         title: 'Zwei-Faktor-Authentifizierung aktiv')
            else
              tag.span(icon_text('shield-x', 'keine 2FA'), class: 'badge text-bg-warning',
                                                           title: 'Zwei-Faktor-Authentifizierung nicht aktiv')
            end
    user == current_user ? link_to_unless_current(badge, two_factor_path) : badge
  end

  def last_login(user)
    user.current_sign_in_at ? l(user.current_sign_in_at) : 'noch nie'
  end

  # what the QR code contains: the secret, and the names the app shows for it.
  # The domain tells the deployments apart
  def two_factor_uri(secret)
    current_user.otp_provisioning_uri(current_user.email, otp_secret: secret, issuer: "Future Kids (#{request.host})")
  end

  def two_factor_qr_code(uri)
    RQRCode::QRCode.new(uri, level: :m).as_svg(viewbox: true, use_path: true).html_safe # rubocop:disable Rails/OutputSafety
  end

  # the card for users without it, unless they have put it off. Not on the
  # pages that are about it anyway
  def two_factor_notice?
    user_signed_in? && !current_user.otp_required_for_login? && cookies[:hide_two_factor_notice].blank? &&
      %w[two_factors credentials].exclude?(controller_name)
  end
end
