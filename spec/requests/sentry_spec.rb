# frozen_string_literal: true

require 'spec_helper'

# see config/initializers/sentry.rb and app/javascript/sentry.js
describe 'Sentry in the browser' do
  let(:policy) { response.headers['Content-Security-Policy'] }
  let(:page) { response.parsed_body }

  it 'is left out without a DSN' do
    get new_user_session_path

    expect(page.at_css('meta[name="sentry"]')).to be_nil
    expect(page.at_css('script[src*="sentry.tracing"]')).to be_nil
    expect(policy).to include("connect-src 'self';")
  end

  context 'with a DSN' do
    before do
      allow(Sentry.configuration).to receive(:dsn)
        .and_return(Sentry::DSN.new('https://public@o1.ingest.example.test/2'))
    end

    it 'gets its settings, the trace of the request and the bundle' do
      get new_user_session_path

      config = page.at_css('meta[name="sentry"]')
      expect(config['data-dsn']).to eq('https://public@o1.ingest.example.test/2')
      expect(config['data-environment']).to eq('test')
      expect(page.at_css('meta[name="sentry-trace"]')).to be_present
      expect(page.at_css('script[src*="sentry.tracing"]')['defer']).to be_present
    end

    it 'may send to the Sentry server' do
      get new_user_session_path

      expect(policy).to include("connect-src 'self' https://o1.ingest.example.test;")
    end
  end
end
