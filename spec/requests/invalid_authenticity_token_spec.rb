# frozen_string_literal: true

require 'spec_helper'

# see ApplicationController#handle_invalid_token
describe 'A request with an invalid CSRF token' do
  around do |example|
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  before { allow(Rails.error).to receive(:report) }

  it 'is reported and sent back to the login page' do
    post user_session_path, params: { authenticity_token: 'stale', user: { email: 'someone@example.com', password: 'x' } }

    expect(response).to redirect_to(new_user_session_path)
    expect(flash[:alert]).to eq(I18n.t('flash.session_expired'))
    expect(Rails.error).to have_received(:report).with(
      an_instance_of(ActionController::InvalidAuthenticityToken),
      severity: :error,
      context: { authenticated: false, session_empty: true, has_remember_token: false }
    )
  end
end
