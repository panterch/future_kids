# frozen_string_literal: true

require 'spec_helper'
require 'sentry/test_helper'

# see ApplicationController#handle_invalid_token
describe 'A request with an invalid CSRF token' do
  around do |example|
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  def post_with_stale_token
    post user_session_path,
         params: { authenticity_token: 'stale', user: { email: 'someone@example.com', password: 'x' } }
  end

  it 'is reported and sent back to the login page' do
    allow(Rails.error).to receive(:report)

    post_with_stale_token

    expect(response).to redirect_to(new_user_session_path)
    expect(flash[:alert]).to eq(I18n.t('flash.session_expired'))
    expect(Rails.error).to have_received(:report).with(
      an_instance_of(ActionController::InvalidAuthenticityToken),
      severity: :error,
      context: { authenticated: false, session_empty: true, has_remember_token: false,
                 hint: { ignore_exclusions: true } }
    )
  end

  it 'is logged with the request details' do
    allow(Rails.logger).to receive(:error)

    post_with_stale_token

    expect(Rails.logger).to have_received(:error).with(
      'CSRF token validation failed: controller=sessions, action=create, User-Agent=, ' \
      'authenticated=false, session_empty=true, has_remember_token=false'
    )
  end

  # sentry-rails excludes InvalidAuthenticityToken by default
  describe 'in Sentry' do
    include Sentry::TestHelper

    # teardown_sentry_test keeps the client with the test DSN, which later
    # specs would see (e.g. the layout's Sentry tags in sentry_spec.rb)
    around do |example|
      client = Sentry.get_main_hub.current_client
      setup_sentry_test
      example.run
    ensure
      teardown_sentry_test
      Sentry.get_main_hub.bind_client(client)
    end

    it 'arrives despite the default exclusion' do
      post_with_stale_token

      types = sentry_events.filter_map { |event| event.to_h.dig(:exception, :values, 0, :type) }
      expect(types).to eq(['ActionController::InvalidAuthenticityToken'])
    end
  end
end
