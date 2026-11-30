# frozen_string_literal: true

require 'spec_helper'

# see config/initializers/sentry.rb and app/javascript/sentry.js
describe 'Sentry' do
  def sign_in_as(user)
    post user_session_path, params: { user: { email: user.email, password: user.password } }
  end

  describe 'on the server' do
    it 'gets the id and role of the signed-in user' do
      admin = create(:admin)
      sign_in_as(admin)
      allow(Sentry).to receive(:set_user)
      allow(Sentry).to receive(:set_tags)

      get kids_path

      expect(Sentry).to have_received(:set_user).with(id: admin.id)
      expect(Sentry).to have_received(:set_tags).with(role: 'Admin')
    end

    it 'gets no user without a sign-in' do
      allow(Sentry).to receive(:set_user)

      get new_user_session_path

      expect(Sentry).not_to have_received(:set_user)
    end
  end

  describe 'in the browser' do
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

      it 'gets no user on the login page' do
        get new_user_session_path

        config = page.at_css('meta[name="sentry"]')
        expect(config['data-user-id']).to be_nil
        expect(config['data-user-role']).to be_nil
      end

      it 'gets the id and role of the signed-in user, nothing else' do
        mentor = create(:mentor)
        sign_in_as(mentor)
        get kids_path

        config = page.at_css('meta[name="sentry"]')
        expect(config['data-user-id']).to eq(mentor.id.to_s)
        expect(config['data-user-role']).to eq('Mentor')
        expect(config.to_html).not_to include(mentor.email, mentor.name)
      end

      it 'may send to the Sentry server' do
        get new_user_session_path

        expect(policy).to include("connect-src 'self' https://o1.ingest.example.test;")
      end
    end
  end

  describe 'logs' do
    def sent(body)
      Sentry.configuration.before_send_log.call(Sentry::LogEvent.new(level: :info, body: body)).body
    end

    it 'leaves out the client IP of the request line' do
      expect(sent('Started GET "/kids?page=2" for 192.0.2.7 at 2026-11-29 12:00:00 +0100'))
        .to eq('Started GET "/kids?page=2" for [Filtered] at 2026-11-29 12:00:00 +0100')
    end

    it 'leaves other lines as they are' do
      expect(sent('Completed 200 OK in 9ms')).to eq('Completed 200 OK in 9ms')
    end
  end
end
