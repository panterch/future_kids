# frozen_string_literal: true

require 'requests/acceptance_helper'

feature 'Login and security page' do
  let(:mentor) { create(:mentor) }

  def change_email(email, current:)
    visit credentials_path
    within('.card', text: 'Mit dieser Adresse') do
      fill_in 'E-Mail', with: email
      fill_in 'Aktuelles Passwort', with: current
      click_button 'E-Mail-Adresse ändern'
    end
  end

  def change_password(password, current:, confirmation: password)
    visit credentials_path
    within('.card', text: 'Neues Passwort') do
      fill_in 'Aktuelles Passwort', with: current
      fill_in 'Neues Passwort', with: password
      fill_in 'Passwort Bestätigung', with: confirmation
      click_button 'Passwort ändern'
    end
  end

  def password_of(user)
    User.find(user.id)
  end

  %i[admin mentor teacher principal].each do |role|
    scenario "changes e-mail address and password with the current password as #{role}" do
      user = create(role)
      log_in(user)
      click_link 'Anmeldung und Sicherheit'

      change_email('new@example.com', current: 'wrong')
      expect(page).to have_css('.invalid-feedback', text: 'ist nicht gültig', count: 1)
      expect(user.reload.email).not_to eq('new@example.com')
      change_email('new@example.com', current: 'spec-password')
      expect(page).to have_text('Deine E-Mail-Adresse wurde geändert')
      expect(user.reload.email).to eq('new@example.com')

      change_password('new-password', current: '')
      expect(page).to have_css('.invalid-feedback', text: 'muss ausgefüllt werden', count: 1)
      expect(password_of(user)).to be_valid_password('spec-password')
      change_password('new-password', current: 'spec-password')
      expect(page).to have_text('Dein Passwort wurde geändert')
      expect(password_of(user)).to be_valid_password('new-password')
    end

    scenario "is linked from one's own form as #{role}, which refuses both" do
      user = create(role)
      log_in(user)
      click_link 'Profil bearbeiten'
      expect(page).to have_current_path(edit_polymorphic_path(user))
      expect(page).to have_no_field('E-Mail')
      expect(page).to have_no_field(type: 'password')
      expect(page).to have_link('Unter «Anmeldung und Sicherheit» ändern', href: credentials_path)

      expect { page.driver.submit :patch, polymorphic_path(user), role => { email: 'new@example.com' } }
        .to raise_error(SecurityError)
      expect { page.driver.submit :patch, polymorphic_path(user), role => { password: 'new-password' } }
        .to raise_error(SecurityError)
      expect(password_of(user)).to have_attributes(email: user.email, encrypted_password: user.encrypted_password)
    end
  end

  scenario 'the own form still saves everything else' do
    log_in(mentor)
    visit edit_mentor_path(mentor)
    fill_in 'Telefon', with: '044 123 45 67'
    find('form.simple_form [type=submit]').click
    expect(mentor.reload.phone).to eq('044 123 45 67')
  end

  scenario 'admins change those of others on the form, without a current password' do
    log_in(create(:admin))
    visit edit_mentor_path(mentor)
    expect(page).to have_field('E-Mail')
    expect(page).to have_no_field('Aktuelles Passwort')
    fill_in 'E-Mail', with: 'new@example.com'
    fill_in 'Passwort', with: 'new-password', exact: true
    fill_in 'Passwort Bestätigung', with: 'new-password'
    find('form.simple_form [type=submit]').click
    expect(password_of(mentor)).to be_valid_password('new-password')
    expect(mentor.reload.email).to eq('new@example.com')
  end

  scenario 'a new password ends the sessions on other devices only' do
    using_session(:other) { log_in(mentor) }
    log_in(mentor)
    change_password('new-password', current: 'spec-password')
    expect(page).to have_current_path(credentials_path)
    using_session(:other) do
      visit credentials_path
      expect(page).to have_current_path(new_user_session_path)
    end
  end

  scenario 'refuses a password that is blank, too short, mistyped or known from a leak' do
    log_in(mentor)
    change_password('', current: 'spec-password')
    expect(page).to have_css('.invalid-feedback', text: 'muss ausgefüllt werden')
    change_password('seven77', current: 'spec-password')
    expect(page).to have_css('.invalid-feedback', text: 'zu kurz')
    change_password('new-password', current: 'spec-password', confirmation: 'other-password')
    expect(page).to have_css('.invalid-feedback', text: 'stimmt nicht')

    allow(Pwned::Password).to receive(:new).with('new-password', anything)
                                           .and_return(instance_double(Pwned::Password, pwned_count: 5))
    change_password('new-password', current: 'spec-password')
    expect(page).to have_css('.invalid-feedback', text: 'Datenlecks')
    expect(password_of(mentor)).to be_valid_password('spec-password')
  end

  scenario 'accepts a password when the leak service fails' do
    failing = instance_double(Pwned::Password)
    allow(failing).to receive(:pwned_count).and_raise(Pwned::Error)
    allow(Pwned::Password).to receive(:new).and_return(failing)
    log_in(mentor)
    change_password('new-password', current: 'spec-password')
    expect(password_of(mentor)).to be_valid_password('new-password')
  end

  scenario 'leaves existing passwords alone that would be refused today' do
    mentor.password = 'welcome'
    mentor.save!(validate: false) # as saved before the rules
    log_in(mentor)
    change_email('new@example.com', current: 'welcome')
    expect(mentor.reload.email).to eq('new@example.com')
  end

  scenario 'shows whether the new password is long enough', :js do
    log_in(mentor)
    visit credentials_path
    expect(page).to have_text('Mindestens 8 Zeichen')
    fill_in 'Neues Passwort', with: 'seven77'
    expect(page).to have_text('Noch 1 Zeichen')
    expect(page).to have_css('.password-length .short', count: 7)
    fill_in 'Neues Passwort', with: 'eight888'
    expect(page).to have_text('Lang genug')
    expect(page).to have_css('.password-length .enough', count: 8)
  end

  scenario 'shows whether the confirmation is the same as the new password', :js do
    log_in(mentor)
    visit credentials_path
    fill_in 'Neues Passwort', with: 'new-password'
    expect(page).to have_no_text('überein')
    fill_in 'Passwort Bestätigung', with: 'new-pass'
    expect(page).to have_css('.text-danger', text: 'Stimmt noch nicht überein')
    fill_in 'Passwort Bestätigung', with: 'new-password'
    expect(page).to have_css('.text-success', text: 'Stimmt überein')
    fill_in 'Neues Passwort', with: 'other-password'
    expect(page).to have_css('.text-danger', text: 'Stimmt noch nicht überein')
  end
end
