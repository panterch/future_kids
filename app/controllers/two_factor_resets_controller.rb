# frozen_string_literal: true

# An admin resets the two-factor authentication of a user who lost their phone
# and recovery codes
class TwoFactorResetsController < ApplicationController
  def create
    user = User.find(params.expect(:user_id))
    authorize! :reset_two_factor, user
    user.reset_two_factor
    redirect_to user, notice: t('two_factors.flash.reset')
  end
end
