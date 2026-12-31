# frozen_string_literal: true

# "Anmeldung und Sicherheit": the signed-in user's own e-mail address and
# password, and the way to their two-factor authentication
# (TwoFactorsController). Both changes need the current password, so that a
# login left open is not enough to take over the account - a password reset
# goes to the e-mail address. The user forms refuse them for one's own account
# (OwnCredentialsGuard).
class CredentialsController < ApplicationController
  authorize_resource class: false

  # Throttle guessing of the current password
  rate_limit to: 10, within: 5.minutes, only: %i[update_email update_password], by: -> { current_user.id },
             with: :render_too_many_requests

  # the records of the two forms. A change is made on a separate one, as
  # current_user is also shown in the layout
  before_action { @email_user = @password_user = current_user }

  def show; end

  def update_email
    @email_user = User.find(current_user.id)
    if @email_user.update_with_password(params.expect(user: %i[email current_password]))
      redirect_to credentials_path, notice: t('credentials.flash.email')
    else
      render :show, status: :unprocessable_content
    end
  end

  def update_password
    @password_user = User.find(current_user.id)
    if change_password(params.expect(user: %i[password password_confirmation current_password]))
      # a new password ends all sessions of the user, except for this one
      bypass_sign_in(@password_user, scope: :user)
      redirect_to credentials_path, notice: t('credentials.flash.password')
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  # Devise takes a blank new password for "no change"
  def change_password(attributes)
    return @password_user.update_with_password(attributes) if attributes[:password].present?

    @password_user.errors.add(:password, :blank)
    false
  end
end
