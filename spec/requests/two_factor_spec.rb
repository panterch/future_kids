# frozen_string_literal: true

require 'requests/acceptance_helper'

feature 'Two-factor authentication' do
  include ActiveSupport::Testing::TimeHelpers
  include ActiveJob::TestHelper

  def submit_password(user, password: user.password)
    visit new_user_session_path
    fill_in 'user_email', with: user.email
    fill_in 'user_password', with: password
    click_button 'Anmelden'
  end

  def submit_code(code)
    fill_in 'Code', with: code
    click_button 'Anmelden'
  end

  describe 'login' do
    let(:user) { create(:admin, :with_two_factor) }

    scenario 'asks for the code of the app after the password' do
      submit_password(user)
      expect(page).to have_current_path(user_otp_path)
      visit kids_path
      expect(page).to have_current_path(new_user_session_path)

      visit user_otp_path
      submit_code(user.current_otp)
      expect(page).to have_text('Erfolgreich angemeldet')
    end

    scenario 'does not get to the code with a wrong password' do
      submit_password(user, password: 'wrong')
      expect(page).to have_text('Ungültige Anmeldedaten')
      expect(user.reload.failed_attempts).to eq(1)
      visit user_otp_path
      expect(page).to have_current_path(new_user_session_path)
    end

    scenario 'does not count a correct password as a failed attempt' do
      submit_password(user)
      expect(user.reload.failed_attempts).to eq(0)
    end

    scenario 'refuses a wrong code and one that was used before' do
      submit_password(user)
      submit_code('000000x')
      expect(page).to have_text('Der Code ist ungültig')

      code = user.current_otp
      user.validate_and_consume_otp!(code)
      submit_code(code)
      expect(page).to have_text('Der Code ist ungültig')
    end

    scenario 'locks the account after repeated wrong codes, also across logins' do
      submit_password(user)
      5.times { submit_code('wrong') }
      submit_password(user)
      5.times { submit_code('wrong') }
      expect(page).to have_text('Zu viele ungültige Codes')
      expect(user.reload).to be_access_locked

      submit_password(user)
      expect(page).to have_text('Ungültige Anmeldedaten')
    end

    scenario 'accepts each recovery code once' do
      code = user.renew_recovery_codes.first
      submit_password(user)
      submit_code(code.upcase)
      expect(page).to have_text('Erfolgreich angemeldet')

      Capybara.reset_sessions!
      submit_password(user)
      submit_code(code)
      expect(page).to have_text('Der Code ist ungültig')
    end

    scenario 'has to be completed within ten minutes' do
      submit_password(user)
      travel_to 11.minutes.from_now do
        submit_code(user.current_otp)
        expect(page).to have_current_path(new_user_session_path)
      end
    end

    scenario 'has to be started again after a change of the password' do
      submit_password(user)
      user.update!(password: 'new-password', password_confirmation: 'new-password')
      submit_code(user.current_otp)
      expect(page).to have_current_path(new_user_session_path)
      visit kids_path
      expect(page).to have_current_path(new_user_session_path)
    end

    it 'accepts a code only once from requests that loaded the user before' do
      [user.renew_recovery_codes.first, user.current_otp].each do |code|
        first, second = Array.new(2) { User.find(user.id) }
        expect(first.consume_second_factor(code)).to be(true)
        expect(second.consume_second_factor(code)).to be(false)
      end
    end

    scenario 'can not be skipped by a direct post to the login' do
      page.driver.post user_session_path, user: { email: user.email, password: user.password }
      visit kids_path
      expect(page).to have_current_path(new_user_session_path)
    end

    scenario 'is asked for after a password reset' do
      token = user.send_reset_password_instructions
      visit edit_user_password_path(reset_password_token: token)
      fill_in 'Neues Passwort', with: 'new-password'
      fill_in 'Passwort Bestätigung', with: 'new-password'
      click_button 'Passwort ändern'
      expect(page).to have_current_path(new_user_session_path)

      submit_password(user, password: 'new-password')
      expect(page).to have_current_path(user_otp_path)
    end
  end

  describe 'setup' do
    let(:user) { create(:mentor) }

    def set_up
      click_button 'Einrichten'
      secret = find_by_id('two-factor-secret').text.delete(' ')
      fill_in 'Code', with: ROTP::TOTP.new(secret).now
      click_button 'Aktivieren'
    end

    scenario 'shows recovery codes and tells the user by mail' do
      log_in(user)
      click_link 'Anmeldung und Sicherheit'
      click_link 'Einrichten'
      perform_enqueued_jobs { set_up }

      expect(page).to have_css('#recovery-codes li', count: 10)
      expect(user.reload).to be_otp_required_for_login
      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to eq('Zwei-Faktor-Authentifizierung aktiviert')
    end

    scenario 'needs a code of the app' do
      log_in(user)
      visit two_factor_path
      click_button 'Einrichten'
      expect(page).to have_css('.two-factor-qr svg')
      fill_in 'Code', with: 'wrong'
      click_button 'Aktivieren'
      expect(page).to have_text('Der Code ist ungültig')
      expect(user.reload).not_to be_otp_required_for_login
    end

    scenario 'does not replace one that was set up elsewhere in the meantime' do
      log_in(user)
      visit two_factor_path
      click_button 'Einrichten'
      pending_secret = find_by_id('two-factor-secret').text.delete(' ')

      user.enable_two_factor(secret = User.generate_otp_secret, ROTP::TOTP.new(secret).now)
      fill_in 'Code', with: ROTP::TOTP.new(pending_secret).now
      click_button 'Aktivieren'
      expect(page).to have_current_path(two_factor_path)
      expect(page).to have_no_css('#recovery-codes')
      expect(user.reload.otp_secret).to eq(secret)
    end

    scenario 'keeps the secret and the recovery codes out of the browser cache' do
      log_in(user)
      visit two_factor_path
      click_button 'Einrichten'
      expect(page.response_headers['cache-control']).to include('no-store')
      secret = find_by_id('two-factor-secret').text.delete(' ')
      fill_in 'Code', with: ROTP::TOTP.new(secret).now
      click_button 'Aktivieren'
      expect(page).to have_css('#recovery-codes')
      expect(page.response_headers['cache-control']).to include('no-store')
    end

    scenario 'is the only page of a user for whom it is mandatory' do
      user.update_columns(two_factor_mandatory: true) # rubocop:disable Rails/SkipsModelValidations
      submit_password(user)
      visit kids_path
      expect(page).to have_current_path(two_factor_path)
      expect(page).to have_text('obligatorisch')
      expect(page).to have_no_css('#navbarNav .nav-link')

      set_up
      click_link 'Ich habe die Codes gespeichert'
      expect(page).to have_no_current_path(two_factor_path)

      visit two_factor_path
      expect(page).to have_button('Neu einrichten')
      expect(page).to have_no_button('Ausschalten')
      page.driver.submit :delete, two_factor_path, otp_attempt: user.reload.renew_recovery_codes.first
      expect(user.reload).to be_otp_required_for_login
    end

    scenario 'can be turned off with a code when it is optional' do
      user.enable_two_factor(secret = User.generate_otp_secret, ROTP::TOTP.new(secret).now)
      code = user.renew_recovery_codes.first
      submit_password(user)
      submit_code(code)

      visit two_factor_path
      within('.card', text: 'nur noch durch das Passwort') do
        fill_in 'Code', with: 'wrong'
        click_button 'Ausschalten'
      end
      expect(user.reload).to be_otp_required_for_login

      code = user.renew_recovery_codes.first
      within('.card', text: 'nur noch durch das Passwort') do
        fill_in 'Code', with: code
        click_button 'Ausschalten'
      end
      expect(page).to have_text('ist ausgeschaltet')
      expect(user.reload).not_to be_otp_required_for_login
    end

    scenario 'is suggested on every page until put off, and by a shield on the avatar', :js do
      log_in(user)
      [two_factor_path, credentials_path].each do |path|
        visit path
        expect(page).to have_css('h1')
        expect(page).to have_no_css('.two-factor-notice')
      end
      [root_path, documents_path, mentor_path(user)].each do |path|
        visit path
        expect(page).to have_link('Jetzt einrichten')
      end
      click_button 'Später'
      expect(page).to have_no_css('.two-factor-notice')
      visit root_path
      expect(page).to have_css('.two-factor-marker')
      expect(page).to have_no_css('.two-factor-notice')
    end

    scenario 'is no longer suggested once it is active' do
      user.enable_two_factor(secret = User.generate_otp_secret, ROTP::TOTP.new(secret).now)
      code = user.renew_recovery_codes.first
      submit_password(user)
      submit_code(code)
      visit root_path
      expect(page).to have_css('.navbar-user')
      expect(page).to have_no_css('.two-factor-notice, .two-factor-marker')
    end
  end

  describe 'administration' do
    let(:admin) { create(:admin) }
    let!(:teacher) { create(:teacher, :with_two_factor, current_sign_in_at: Time.zone.local(2026, 5, 4, 12)) }

    scenario 'shows the status in the list of admins only' do
      create(:admin, :with_two_factor)
      create(:mentor)
      create(:principal)
      log_in(admin)
      visit admins_path
      expect(page).to have_css('.badge', text: /\A2FA\z/, count: 1)
      expect(page).to have_css('.badge', text: 'keine 2FA', count: 1)
      expect(page).to have_no_text('Letzte Anmeldung')

      [mentors_path, teachers_path, principals_path].each do |path|
        visit path
        expect(page).to have_css('table .avatar')
        expect(page).to have_no_text('2FA')
        expect(page).to have_no_text('Letzte Anmeldung')
      end
    end

    scenario "links one's own status to the settings, not that of others" do
      create(:admin, :with_two_factor)
      log_in(admin)
      visit admins_path
      expect(page).to have_css('a .badge', count: 1)
      click_link 'keine 2FA'
      expect(page).to have_current_path(two_factor_path)
      expect(page).to have_no_css('a .badge')
    end

    scenario "shows the status and the last login on a user's page, to admins only" do
      log_in(admin)
      visit teacher_path(teacher)
      expect(page).to have_css('.badge', text: /\A2FA\z/)
      expect(page).to have_text('4. Mai 2026')
      visit teacher_path(create(:teacher))
      expect(page).to have_css('.badge', text: 'keine 2FA')
      expect(page).to have_text('noch nie')

      Capybara.reset_sessions!
      log_in(create(:principal, schools: [teacher.school]))
      visit teacher_path(teacher)
      expect(page).to have_text(teacher.name)
      expect(page).to have_no_css('.badge')
      expect(page).to have_no_text('Letzte Anmeldung')
    end

    scenario 'shows users their own status, but no internal information' do
      [create(:mentor), create(:teacher), create(:principal)].each do |user|
        Capybara.reset_sessions!
        log_in(user)
        visit polymorphic_path(user)
        expect(page).to have_css('a .badge', text: 'keine 2FA')
        expect(page).to have_no_text('Projektinterne Informationen')
        expect(page).to have_no_text('Letzte Anmeldung')
      end
    end

    scenario 'keeps the internal information of principals and admins apart, for admins' do
      Site.load.update!(feature_coach: false)
      log_in(admin)
      [create(:principal), create(:admin)].each do |user|
        visit polymorphic_path(user)
        expect(page).to have_css('.card', text: /Projektinterne Informationen.*Letzte Anmeldung/m)
        expect(page).to have_css('.card', text: /Persönliche Angaben.*keine 2FA/m)
      end
    end

    scenario "shows mentors neither the status nor the internal information of their kid's admin" do
      mentor = create(:mentor)
      create(:kid, mentor: mentor, admin: admin)
      log_in(mentor)
      visit admin_path(admin)
      expect(page).to have_text(admin.email)
      expect(page).to have_no_css('.badge')
      expect(page).to have_no_text('Projektinterne Informationen')
    end

    scenario 'resets it for a user, who has to set it up again' do
      log_in(admin)
      visit teacher_path(teacher)
      expect(page).to have_text('Registriert am')
      click_link 'Zurücksetzen'
      expect(page).to have_text('wurde zurückgesetzt')
      expect(teacher.reload).to have_attributes(otp_required_for_login: false, otp_secret: nil,
                                                two_factor_setup_required?: true)
    end

    scenario 'can not be reset by others or for oneself' do
      log_in(create(:principal, schools: [teacher.school]))
      page.driver.post user_two_factor_reset_path(teacher)
      expect(teacher.reload).to be_otp_required_for_login

      expect(Ability.new(admin)).to be_cannot(:reset_two_factor, admin)
    end

    scenario 'makes it mandatory for an existing user' do
      log_in(admin)
      visit edit_teacher_path(teacher)
      check 'Zwei-Faktor-Authentifizierung obligatorisch'
      click_button 'Lehrperson aktualisieren', match: :first
      expect(teacher.reload).to be_two_factor_mandatory
    end

    scenario 'is mandatory for new users by default' do
      expect(Teacher.new).to be_two_factor_mandatory
    end
  end
end
