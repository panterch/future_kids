# frozen_string_literal: true

# The user forms (admins, mentors, teachers, principals) set the e-mail address
# and password of others only. One's own need the current password, see
# CredentialsController.
module OwnCredentialsGuard
  extend ActiveSupport::Concern

  included do
    before_action :refuse_own_credentials, only: :update
  end

  private

  def refuse_own_credentials
    return unless params[:id].to_i == current_user.id

    submitted = %w[email password password_confirmation].select { |field| params_key_present?(params, field) }
    return if submitted.empty?

    raise SecurityError, "User #{current_user.id} not allowed to change own #{submitted.join(', ')} here"
  end
end
